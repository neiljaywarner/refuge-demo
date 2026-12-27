#!/usr/bin/env bash
# Reset invite-only club tables for a public demo sandbox.
#
# Designed for a daily VPS cron job or systemd timer. Safe to run more than
# once: empty tables stay empty, and the append-only audit trigger is disabled
# and re-enabled inside one transaction so it stays enabled on commit or rollback.
#
# Required:
#   CLUB_DEMO_RESET_CONFIRM=reset-club-demo
#   CLUB_DEMO_RESET_DB or PGDATABASE
#     Target database name. There is no default.
#
# Optional:
#   PG_CONTAINER           Postgres container id. When unset, the script looks up
#                          the postgres service in this Compose project only.
#   COMPOSE_PROJECT_NAME   Compose project used for that lookup.
#   COMPOSE_FILE           Compose file (default: infra/compose.yaml next to this script)
#   CLUB_DEMO_RESET_USER   Database role (default: postgres)
#
# Discovery refuses to run unless exactly one matching container is found.
# Set PG_CONTAINER explicitly when the lookup is empty or ambiguous.
#
# Example (daily timer):
#   CLUB_DEMO_RESET_CONFIRM=reset-club-demo \
#   CLUB_DEMO_RESET_DB=refuge_demo \
#   bash infra/scripts/reset_club_demo.sh

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INFRA_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
COMPOSE_FILE="${COMPOSE_FILE:-${INFRA_DIR}/compose.yaml}"

CONFIRM="${CLUB_DEMO_RESET_CONFIRM:-}"
if [[ "${CONFIRM}" != "reset-club-demo" ]]; then
  echo "Refusing to reset club demo data." >&2
  echo "Set CLUB_DEMO_RESET_CONFIRM=reset-club-demo to confirm this is a demo database." >&2
  exit 1
fi

DB_NAME="${CLUB_DEMO_RESET_DB:-${PGDATABASE:-}}"
if [[ -z "${DB_NAME}" ]]; then
  echo "Refusing to reset: set CLUB_DEMO_RESET_DB or PGDATABASE to the target database." >&2
  echo "The script does not default the database name." >&2
  exit 1
fi

DB_USER="${CLUB_DEMO_RESET_USER:-postgres}"

if [[ ! "${DB_NAME}" =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]]; then
  echo "Refusing to reset: database name is not a simple identifier." >&2
  exit 1
fi

refuse_container_lookup() {
  local count="$1"
  echo "Refusing to reset: found ${count} postgres container(s) for this Compose project." >&2
  echo "Set PG_CONTAINER to the intended container id." >&2
  exit 1
}

collect_container_ids() {
  local raw="$1"
  MATCHED_CONTAINERS=()
  local id
  while IFS= read -r id; do
    if [[ -n "${id}" ]]; then
      MATCHED_CONTAINERS+=("${id}")
    fi
  done <<< "${raw}"
}

PG_CONTAINER="${PG_CONTAINER:-}"
if [[ -z "${PG_CONTAINER}" ]]; then
  if ! command -v docker >/dev/null 2>&1; then
    echo "Refusing to reset: docker is not available." >&2
    echo "Set PG_CONTAINER to the intended container id." >&2
    exit 1
  fi

  if docker compose version >/dev/null 2>&1; then
    compose_args=(-f "${COMPOSE_FILE}" --project-directory "${INFRA_DIR}")
    if [[ -n "${COMPOSE_PROJECT_NAME:-}" ]]; then
      compose_args=(-p "${COMPOSE_PROJECT_NAME}" "${compose_args[@]}")
    fi
    collect_container_ids "$(docker compose "${compose_args[@]}" ps -q postgres)"
  else
    project="${COMPOSE_PROJECT_NAME:-}"
    if [[ -z "${project}" ]]; then
      echo "Refusing to reset: docker compose is unavailable and COMPOSE_PROJECT_NAME is unset." >&2
      echo "Set PG_CONTAINER to the intended container id." >&2
      exit 1
    fi
    collect_container_ids "$(
      docker ps -q \
        --filter "label=com.docker.compose.project=${project}" \
        --filter "label=com.docker.compose.service=postgres"
    )"
  fi

  if [[ ${#MATCHED_CONTAINERS[@]} -ne 1 ]]; then
    refuse_container_lookup "${#MATCHED_CONTAINERS[@]}"
  fi
  PG_CONTAINER="${MATCHED_CONTAINERS[0]}"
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
