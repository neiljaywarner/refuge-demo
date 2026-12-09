#!/usr/bin/env bash
# Proves one offline maker_messages write reaches a second PowerSync client.
# Scenario: infra/powersync/offline_round.feature
#
# Ephemeral stack (CI): bash infra/scripts/verify_powersync.sh
# Existing stack, no teardown: bash infra/scripts/verify_powersync.sh --live
#
# The script never prints the env file. Failure logs redact URIs and tokens.

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
COMPOSE_FILE="${ROOT_DIR}/infra/compose.yaml"
FEATURE_FILE="${ROOT_DIR}/infra/powersync/offline_round.feature"
CLIENT_JS="${ROOT_DIR}/infra/powersync/offline_round.mjs"

compose_cmd() {
  docker compose -p "$PROJECT_NAME" -f "$COMPOSE_FILE" --env-file "$TMP_ENV" "$@"
}

provision_powersync_storage() {
  compose_cmd exec -T -e POWERSYNC_DB_PASSWORD="$POWERSYNC_DB_PASSWORD" postgres \
    sh -c 'psql -v ON_ERROR_STOP=1 -U postgres -d postgres -v pw="$POWERSYNC_DB_PASSWORD"' <<'SQL'
SELECT format(
  'CREATE ROLE powersync_role LOGIN REPLICATION NOSUPERUSER NOCREATEDB NOCREATEROLE PASSWORD %L',
  :'pw'
)
WHERE NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'powersync_role')
\gexec
ALTER ROLE powersync_role WITH LOGIN REPLICATION NOSUPERUSER NOCREATEDB NOCREATEROLE PASSWORD :'pw';
SELECT 'CREATE DATABASE powersync_storage OWNER powersync_role'
WHERE NOT EXISTS (SELECT 1 FROM pg_database WHERE datname = 'powersync_storage')
\gexec
REVOKE ALL ON DATABASE powersync_storage FROM PUBLIC;
GRANT CONNECT ON DATABASE refuge_demo TO powersync_role;
GRANT CONNECT ON DATABASE powersync_storage TO powersync_role;
SQL

  compose_cmd exec -T postgres \
    psql -v ON_ERROR_STOP=1 -U postgres -d powersync_storage <<'SQL'
ALTER SCHEMA public OWNER TO powersync_role;
REVOKE ALL ON SCHEMA public FROM PUBLIC;
GRANT ALL ON SCHEMA public TO powersync_role;
SQL
}

if [[ "${1:-}" == "--provision-only" ]]; then
  if [[ $# -ne 3 || -z "${2:-}" || -z "${3:-}" ]]; then
    echo "Usage: $0 --provision-only <project_name> <env_file>" >&2
    exit 2
  fi
  PROJECT_NAME="$2"
  TMP_ENV="$3"
  if [[ ! -f "$TMP_ENV" ]]; then
    echo "Provision env file not found." >&2
    exit 1
  fi
  set -a
  # shellcheck disable=SC1090
  source "$TMP_ENV"
  set +a
  : "${POWERSYNC_DB_PASSWORD:?POWERSYNC_DB_PASSWORD is required}"
  provision_powersync_storage
  exit 0
fi

MODE="ephemeral"
if [[ "${1:-}" == "--live" ]]; then
  MODE="live"
fi

NOTE_BODY="Northstar Maker Collective workshop note"
NOTE_CHANNEL="workshop"
NOTE_ID="$(python3 -c 'import uuid; print(uuid.uuid4())')"

WORK="$(mktemp -d /tmp/refuge-ps-proof.XXXXXX)"
TMP_ENV="$(mktemp)"
CLIENT_ENV="$(mktemp)"
PROJECT_NAME=""

redact() {
  sed -E \
    -e 's#postgres(ql)?://[^[:space:]]+#postgresql://redacted#g' \
    -e 's#eyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+#eyJ.redacted#g' \
    -e 's#(PS_JWK_K|PASSWORD(_ENC)?|TOKEN)=[^[:space:]]+#\1=redacted#g'
}

# Initdb answers on a socket-only temporary server, stops, then starts for
# real. TCP with the superuser password answers only on the final server.
# Two successes still guard the restart window.
wait_for_postgres() {
  local ready=0
  local _
  for _ in $(seq 1 40); do
    if compose_cmd exec -T postgres \
      sh -c 'PGPASSWORD="$POSTGRES_PASSWORD" psql -h 127.0.0.1 -U postgres -d refuge_demo -tAc "SELECT 1"' \
      >/dev/null 2>&1; then
      sleep 2
      if compose_cmd exec -T postgres \
        sh -c 'PGPASSWORD="$POSTGRES_PASSWORD" psql -h 127.0.0.1 -U postgres -d refuge_demo -tAc "SELECT 1"' \
        >/dev/null 2>&1; then
        ready=1
        break
      fi
    fi
    sleep 1
  done
  [[ "$ready" == 1 ]]
}

cleanup() {
  local exit_code=$?
  if [[ $exit_code -ne 0 && -n "$PROJECT_NAME" ]]; then
    echo "=== PowerSync proof failed. Next: rerun after reading the redacted logs. ===" >&2
    compose_cmd logs --tail=120 2>&1 | redact >&2 || true
  fi
  if [[ "$MODE" == "ephemeral" && "$PROJECT_NAME" == refuge_ps_proof_* ]]; then
    compose_cmd down -v --remove-orphans >/dev/null 2>&1 || true
  fi
  if [[ -n "${WORK:-}" && -d "$WORK" ]]; then
    docker run --rm -v "$WORK:/work" node:22-bookworm rm -rf /work/node_modules >/dev/null 2>&1 || true
  fi
  rm -rf "$WORK" || true
  rm -f "$TMP_ENV" "${TMP_ENV}.next" "$CLIENT_ENV" || true
  exit "$exit_code"
}
trap cleanup EXIT

grep -q 'An offline workshop message shows up on a second client' "$FEATURE_FILE"
grep -q "$NOTE_BODY" "$FEATURE_FILE"
grep -q "channel \"${NOTE_CHANNEL}\"" "$FEATURE_FILE"

if [[ "$MODE" == "live" ]]; then
  ENV_FILE="${ENV_FILE:-${ROOT_DIR}/.env}"
  if [[ ! -f "$ENV_FILE" ]]; then
    echo "Live proof needs an env file next to the checkout. Not printing it." >&2
    exit 1
  fi
  chmod 600 "$ENV_FILE"
  umask 077
  if ! grep -q '^POWERSYNC_DB_PASSWORD=.' "$ENV_FILE"; then
    printf 'POWERSYNC_DB_PASSWORD=%s\n' "$(openssl rand -hex 24)" >>"$ENV_FILE"
  fi
  if ! grep -q '^PS_JWK_K=.' "$ENV_FILE"; then
    printf 'PS_JWK_K=%s\n' "$(openssl rand -base64 32 | tr '+/' '-_' | tr -d '=')" >>"$ENV_FILE"
  fi
  chmod 600 "$ENV_FILE"
  cp "$ENV_FILE" "$TMP_ENV"
  chmod 600 "$TMP_ENV"
  PROJECT_NAME="$(docker ps --filter 'label=com.docker.compose.service=postgres' --format '{{.Label "com.docker.compose.project"}}' | grep -v '^refuge_ps_proof_' | head -n 1 || true)"
  if [[ -z "$PROJECT_NAME" ]]; then
    PROJECT_NAME="${COMPOSE_PROJECT_NAME:-refuge-demo}"
  fi
else
  PROJECT_NAME="refuge_ps_proof_$$"
  umask 077
  cat >"$TMP_ENV" <<EOF
POSTGRES_SUPERUSER_PASSWORD=$(openssl rand -hex 16)
REFUGE_DEMO_DB_PASSWORD=$(openssl rand -hex 16)
BEMA_DEMO_DB_PASSWORD=$(openssl rand -hex 16)
REFUGE_DEMO_SESSION_SECRET=$(openssl rand -hex 24)
BEMA_DEMO_SESSION_SECRET=$(openssl rand -hex 24)
REFUGE_DEMO_SERVICE_SECRET=$(openssl rand -hex 16)
BEMA_DEMO_SERVICE_SECRET=$(openssl rand -hex 16)
DEMO_UNLOCK_CODE=ci-unlock
DEMO_ADMIN_RESET_TOKEN=$(openssl rand -hex 16)
POWERSYNC_DB_PASSWORD=$(openssl rand -hex 16)
PS_JWK_K=$(openssl rand -base64 32 | tr '+/' '-_' | tr -d '=')
EOF
  chmod 600 "$TMP_ENV"
fi

set -a
# shellcheck disable=SC1090
source "$TMP_ENV"
set +a

if [[ -z "${POWERSYNC_DB_PASSWORD:-}" || -z "${PS_JWK_K:-}" || -z "${REFUGE_DEMO_DB_PASSWORD:-}" ]]; then
  echo "PowerSync proof is missing a required env key. Not printing values." >&2
  exit 1
fi

# ALTER ROLE keeps the raw password. The compose URIs use the encoded form
# so reserved characters stay inside the password component.
encoded_pw="$(
  POWERSYNC_DB_PASSWORD="$POWERSYNC_DB_PASSWORD" python3 - <<'PY'
import os
import urllib.parse
print(urllib.parse.quote(os.environ["POWERSYNC_DB_PASSWORD"], safe=""))
PY
)"
grep -v '^POWERSYNC_DB_PASSWORD_ENC=' "$TMP_ENV" >"${TMP_ENV}.next"
printf 'POWERSYNC_DB_PASSWORD_ENC=%s\n' "$encoded_pw" >>"${TMP_ENV}.next"
mv "${TMP_ENV}.next" "$TMP_ENV"
chmod 600 "$TMP_ENV"
unset encoded_pw
set -a
# shellcheck disable=SC1090
source "$TMP_ENV"
set +a

echo "==> Starting Postgres for the PowerSync proof (project ${PROJECT_NAME})"
compose_cmd up -d postgres

echo "==> Waiting for Postgres"
if ! wait_for_postgres; then
  echo "Postgres did not become ready. Next: docker compose -p ${PROJECT_NAME} -f infra/compose.yaml logs postgres" >&2
  exit 1
fi

wal_level="$(compose_cmd exec -T postgres psql -U postgres -d postgres -tAc 'SHOW wal_level' | tr -d '[:space:]')"
if [[ "$wal_level" != "logical" ]]; then
  echo "==> wal_level is ${wal_level}. Recreating only postgres so logical replication can start. The volume stays."
  compose_cmd up -d --force-recreate --no-deps postgres
  if ! wait_for_postgres; then
    echo "Postgres did not return after the logical-replication recreate." >&2
    exit 1
  fi
  wal_level="$(compose_cmd exec -T postgres psql -U postgres -d postgres -tAc 'SHOW wal_level' | tr -d '[:space:]')"
  if [[ "$wal_level" != "logical" ]]; then
    echo "wal_level is still ${wal_level}. Next: confirm the postgres command in infra/compose.yaml includes wal_level=logical." >&2
    exit 1
  fi
fi

echo "==> Ensuring maker_messages, the powersync publication, and storage database"
provision_powersync_storage

compose_cmd exec -T postgres \
  psql -v ON_ERROR_STOP=1 -U postgres -d refuge_demo <<'SQL'
CREATE TABLE IF NOT EXISTS maker_messages (
  id TEXT PRIMARY KEY,
  channel_name TEXT NOT NULL,
  body TEXT NOT NULL
);
GRANT USAGE ON SCHEMA public TO powersync_role;
GRANT SELECT ON TABLE maker_messages TO powersync_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE maker_messages TO refuge_demo_user;
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_publication WHERE pubname = 'powersync') THEN
    CREATE PUBLICATION powersync FOR TABLE maker_messages;
  ELSIF NOT EXISTS (
    SELECT 1
    FROM pg_publication_rel pr
    JOIN pg_publication p ON p.oid = pr.prpubid
    JOIN pg_class c ON c.oid = pr.prrelid
    WHERE p.pubname = 'powersync' AND c.relname = 'maker_messages'
  ) THEN
    ALTER PUBLICATION powersync ADD TABLE maker_messages;
  END IF;
END $$;
SQL

echo "==> Starting the PowerSync service beside Postgres"
compose_cmd --profile powersync up -d powersync

echo "==> Waiting for PowerSync liveness"
live=0
for _ in $(seq 1 36); do
  if compose_cmd exec -T powersync node -e "fetch('http://127.0.0.1:8080/probes/liveness').then((r) => process.exit(r.ok ? 0 : 1)).catch(() => process.exit(1))" >/dev/null 2>&1; then
    live=1
    break
  fi
  sleep 5
done
if [[ "$live" != 1 ]]; then
  echo "PowerSync liveness did not pass. Next: docker compose -p ${PROJECT_NAME} --profile powersync -f infra/compose.yaml logs powersync" >&2
  exit 1
fi

echo "==> Minting a demo token"
token="$(
  PS_JWK_K="$PS_JWK_K" python3 - <<'PY'
import base64, hashlib, hmac, json, os, time

def b64(raw):
    return base64.urlsafe_b64encode(raw).rstrip(b"=").decode()

secret = os.environ["PS_JWK_K"]
pad = "=" * (-len(secret) % 4)
key = base64.urlsafe_b64decode(secret + pad)
now = int(time.time())
header = b64(json.dumps({"alg": "HS256", "typ": "JWT", "kid": "demo"}, separators=(",", ":")).encode())
payload = b64(json.dumps({
    "sub": "northstar-maker",
    "aud": "powersync",
    "iat": now,
    "exp": now + 3600,
}, separators=(",", ":")).encode())
sig = b64(hmac.new(key, f"{header}.{payload}".encode(), hashlib.sha256).digest())
print(f"{header}.{payload}.{sig}")
PY
)"

umask 077
cat >"$CLIENT_ENV" <<EOF
POWERSYNC_URL=http://powersync:8080
POWERSYNC_TOKEN=${token}
PGHOST=postgres
PGPORT=5432
PGUSER=refuge_demo_user
PGPASSWORD=${REFUGE_DEMO_DB_PASSWORD}
PGDATABASE=refuge_demo
NOTE_ID=${NOTE_ID}
NOTE_BODY=${NOTE_BODY}
NOTE_CHANNEL=${NOTE_CHANNEL}
EOF
chmod 600 "$CLIENT_ENV"
unset token

cp "$CLIENT_JS" "$WORK/offline_round.mjs"

echo "==> Installing the PowerSync Node client"
docker run --rm --user "$(id -u):$(id -g)" -e HOME=/work -v "$WORK:/work" -w /work node:22-bookworm \
  npm install --omit=dev --no-audit --no-fund \
  @powersync/node@1.3.1 better-sqlite3@12.10.0 pg@8.13.1

ps_cid="$(compose_cmd ps -q powersync)"
net="$(docker inspect -f '{{range $name, $_ := .NetworkSettings.Networks}}{{println $name}}{{end}}' "$ps_cid" | head -n 1)"
if [[ -z "$net" ]]; then
  echo "Could not find the PowerSync Docker network." >&2
  exit 1
fi

echo "==> Running the offline write and the second client read"
docker run --rm \
  --user "$(id -u):$(id -g)" \
  --network "$net" \
  --env-file "$CLIENT_ENV" \
  -e HOME=/work \
  -v "$WORK:/work" \
  -w /work \
  node:22-bookworm \
  node offline_round.mjs

echo "==> PowerSync proof passed for ${NOTE_ID}"
