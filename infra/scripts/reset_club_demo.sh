#!/usr/bin/env bash
# Reset invite-only club tables for a public demo sandbox.
#
# Designed for a daily VPS cron job or systemd timer. Safe to run more than
# once: empty tables stay empty, and the append-only audit trigger is disabled
# and re-enabled inside one transaction so it stays enabled on commit or rollback.
#
# Required:
#   CLUB_DEMO_RESET_CONFIRM=reset-club-demo
#
# Optional:
#   PG_CONTAINER          Postgres container id (defaults to the compose postgres service)
#   CLUB_DEMO_RESET_DB    Database name (default: refuge_demo)
#   CLUB_DEMO_RESET_USER  Database role (default: postgres)
#
# Example (daily timer):
#   CLUB_DEMO_RESET_CONFIRM=reset-club-demo bash infra/scripts/reset_club_demo.sh

set -euo pipefail

CONFIRM="${CLUB_DEMO_RESET_CONFIRM:-}"
if [[ "${CONFIRM}" != "reset-club-demo" ]]; then
  echo "Refusing to reset club demo data." >&2
  echo "Set CLUB_DEMO_RESET_CONFIRM=reset-club-demo to confirm this is a demo database." >&2
  exit 1
fi

DB_NAME="${CLUB_DEMO_RESET_DB:-refuge_demo}"
DB_USER="${CLUB_DEMO_RESET_USER:-postgres}"

if [[ ! "${DB_NAME}" =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]]; then
  echo "Refusing to reset: database name is not a simple identifier." >&2
  exit 1
fi

PG_CONTAINER="${PG_CONTAINER:-}"
if [[ -z "${PG_CONTAINER}" ]]; then
  if command -v docker >/dev/null 2>&1; then
    PG_CONTAINER="$(docker ps -q --filter label=com.docker.compose.service=postgres | head -n1)"
  fi
fi

if [[ -z "${PG_CONTAINER}" ]]; then
  echo "Postgres container is not running." >&2
  exit 1
fi

# One transaction: disable the append-only trigger, wipe club tables, re-enable.
# Postgres rolls DISABLE/ENABLE TRIGGER back with the transaction, so a failure
# cannot leave club_audit writable.
docker exec -i "${PG_CONTAINER}" \
  psql -U "${DB_USER}" -d "${DB_NAME}" -v ON_ERROR_STOP=1 <<'SQL'
BEGIN;

DO $$
DECLARE
  tbl TEXT;
BEGIN
  IF to_regclass('public.club_audit') IS NOT NULL THEN
    EXECUTE 'ALTER TABLE club_audit DISABLE TRIGGER club_audit_no_change';
  END IF;

  FOREACH tbl IN ARRAY ARRAY[
    'club_reports',
    'club_content',
    'club_mutes',
    'club_dm_optin',
    'club_settings',
    'club_invites',
    'club_members',
    'club_audit'
  ]
  LOOP
    IF to_regclass('public.' || tbl) IS NOT NULL THEN
      EXECUTE format('TRUNCATE TABLE %I RESTART IDENTITY', tbl);
    END IF;
  END LOOP;

  IF to_regclass('public.club_audit') IS NOT NULL THEN
    EXECUTE 'ALTER TABLE club_audit ENABLE TRIGGER club_audit_no_change';
  END IF;
END $$;

COMMIT;
SQL

echo "Club demo tables reset."
