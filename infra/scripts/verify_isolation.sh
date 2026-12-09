#!/usr/bin/env bash
# Proves HTTP batch, seed, role, Postgres DB, and PowerSync storage isolation
# between refuge-demo and bema-demo.
# Run in CI with ephemeral test secrets; tears down volumes cleanly on exit.

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
COMPOSE_FILE="${ROOT_DIR}/infra/compose.yaml"
PROJECT_NAME="${COMPOSE_PROJECT_NAME:-refuge_verify_$$}"
TMP_ENV="$(mktemp)"
TMP_OVERRIDE="$(mktemp)"

compose_cmd() {
  docker compose -p "$PROJECT_NAME" -f "$COMPOSE_FILE" -f "$TMP_OVERRIDE" --env-file "$TMP_ENV" "$@"
}

cleanup() {
  local exit_code=$?
  if [[ $exit_code -ne 0 ]]; then
    echo "=== Docker Compose Logs on Failure ===" >&2
    compose_cmd logs --tail=80 >&2 || true
  fi
  compose_cmd down -v --remove-orphans >/dev/null 2>&1 || true
  rm -f "$TMP_ENV" "$TMP_OVERRIDE"
}
trap cleanup EXIT

echo "==> Running unit tests for tenant seeds & PowerSync batch validation..."
(
  cd "${ROOT_DIR}/server/refuge_demo_server"
  dart test test/sync_batch_and_seed_test.dart
)

mkdir -p "${ROOT_DIR}/sites/demo" "${ROOT_DIR}/sites/bemademo"
[[ -f "${ROOT_DIR}/sites/demo/index.html" ]] || echo "<!doctype html><html><body>demo</body></html>" > "${ROOT_DIR}/sites/demo/index.html"
[[ -f "${ROOT_DIR}/sites/bemademo/index.html" ]] || echo "<!doctype html><html><body>bemademo</body></html>" > "${ROOT_DIR}/sites/bemademo/index.html"

read -r REFUGE_HTTP_PORT BEMA_HTTP_PORT < <(
  python3 - <<'PY'
import socket
s1 = socket.socket()
s1.bind(('127.0.0.1', 0))
s2 = socket.socket()
s2.bind(('127.0.0.1', 0))
print(f'{s1.getsockname()[1]} {s2.getsockname()[1]}')
s1.close()
s2.close()
PY
)

cat > "$TMP_OVERRIDE" <<EOF
services:
  refuge-demo-server:
    ports:
      - "127.0.0.1:${REFUGE_HTTP_PORT}:8082"
  bema-demo-server:
    ports:
      - "127.0.0.1:${BEMA_HTTP_PORT}:8082"
EOF

POWERSYNC_DB_PASSWORD="$(openssl rand -hex 16)"
cat > "$TMP_ENV" <<EOF
POSTGRES_SUPERUSER_PASSWORD=$(openssl rand -hex 16)
REFUGE_DEMO_DB_PASSWORD=$(openssl rand -hex 16)
BEMA_DEMO_DB_PASSWORD=$(openssl rand -hex 16)
REFUGE_DEMO_SESSION_SECRET=$(openssl rand -hex 24)
BEMA_DEMO_SESSION_SECRET=$(openssl rand -hex 24)
REFUGE_DEMO_SERVICE_SECRET=$(openssl rand -hex 16)
BEMA_DEMO_SERVICE_SECRET=$(openssl rand -hex 16)
POWERSYNC_DB_PASSWORD=${POWERSYNC_DB_PASSWORD}
DEMO_UNLOCK_CODE=ci-unlock
DEMO_ADMIN_RESET_TOKEN=$(openssl rand -hex 16)
EOF

# shellcheck source=/dev/null
source "$TMP_ENV"

echo "==> Starting isolated Postgres + dual Serverpod 4 containers (project: ${PROJECT_NAME})..."
compose_cmd up -d --build postgres refuge-demo-server bema-demo-server

for svc in refuge-demo-server bema-demo-server; do
  echo "==> Waiting for ${svc} health..."
  svc_ready=0
  for _ in $(seq 1 30); do
    if compose_cmd exec -T "$svc" wget -qO- http://127.0.0.1:8082/status; then
      echo ""
      svc_ready=1
      break
    fi
    sleep 1
  done
  if [[ "$svc_ready" != 1 ]]; then
    echo "ERROR: ${svc} did not become healthy within 30s" >&2
    exit 1
  fi
done

echo "==> Checking /status isolation..."
refuge_status="$(compose_cmd exec -T refuge-demo-server wget -qO- http://127.0.0.1:8082/status)"
bema_status="$(compose_cmd exec -T bema-demo-server wget -qO- http://127.0.0.1:8082/status)"
echo "refuge-demo-server /status: ${refuge_status}"
echo "bema-demo-server /status:   ${bema_status}"
grep -q '"database":"refuge_demo"' <<<"$refuge_status"
grep -q '"database":"bema_demo"' <<<"$bema_status"

echo "==> Proving cross-tenant HTTP seed & PowerSync batch isolation..."
(
  cd "$ROOT_DIR"
  dart run tool/verify_cross_tenant_isolation.dart \
    --tenant-a "http://127.0.0.1:${REFUGE_HTTP_PORT}" \
    --tenant-b "http://127.0.0.1:${BEMA_HTTP_PORT}"
)

echo "==> Proving own-database access succeeds and cross-database access is denied..."
compose_cmd exec -T -e PGPASSWORD="$REFUGE_DEMO_DB_PASSWORD" postgres \
  psql -h 127.0.0.1 -U refuge_demo_user -d refuge_demo -c 'SELECT 1;' >/dev/null
compose_cmd exec -T -e PGPASSWORD="$BEMA_DEMO_DB_PASSWORD" postgres \
  psql -h 127.0.0.1 -U bema_demo_user -d bema_demo -c 'SELECT 1;' >/dev/null

if compose_cmd exec -T -e PGPASSWORD="$REFUGE_DEMO_DB_PASSWORD" postgres \
  psql -h 127.0.0.1 -U refuge_demo_user -d bema_demo -c 'SELECT 1;' >/dev/null 2>&1; then
  echo "ERROR: refuge_demo_user was able to connect to bema_demo!" >&2
  exit 1
fi
if compose_cmd exec -T -e PGPASSWORD="$BEMA_DEMO_DB_PASSWORD" postgres \
  psql -h 127.0.0.1 -U bema_demo_user -d refuge_demo -c 'SELECT 1;' >/dev/null 2>&1; then
  echo "ERROR: bema_demo_user was able to connect to refuge_demo!" >&2
  exit 1
fi

echo "==> Proving PowerSync storage DB and replication role stay isolated..."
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
REVOKE ALL ON DATABASE bema_demo FROM powersync_role;
GRANT CONNECT ON DATABASE powersync_storage TO powersync_role;
SQL

if compose_cmd exec -T -e PGPASSWORD="$REFUGE_DEMO_DB_PASSWORD" postgres \
  psql -h 127.0.0.1 -U refuge_demo_user -d powersync_storage -c 'SELECT 1;' >/dev/null 2>&1; then
  echo "ERROR: refuge_demo_user was able to connect to powersync_storage!" >&2
  exit 1
fi
if compose_cmd exec -T -e PGPASSWORD="$BEMA_DEMO_DB_PASSWORD" postgres \
  psql -h 127.0.0.1 -U bema_demo_user -d powersync_storage -c 'SELECT 1;' >/dev/null 2>&1; then
  echo "ERROR: bema_demo_user was able to connect to powersync_storage!" >&2
  exit 1
fi
if compose_cmd exec -T -e PGPASSWORD="$POWERSYNC_DB_PASSWORD" postgres \
  psql -h 127.0.0.1 -U powersync_role -d bema_demo -c 'SELECT 1;' >/dev/null 2>&1; then
  echo "ERROR: powersync_role was able to connect to bema_demo!" >&2
  exit 1
fi

bema_pub_count="$(
  compose_cmd exec -T postgres \
    psql -U postgres -d bema_demo -tAc 'SELECT count(*) FROM pg_publication_tables;' \
    | tr -d '[:space:]'
)"
if [[ "$bema_pub_count" != "0" ]]; then
  echo "ERROR: expected zero PowerSync publications in bema_demo, got ${bema_pub_count}!" >&2
  exit 1
fi
echo "Cross-DB, PowerSync storage, and publication isolation verified."

echo "==> Proving stopping bema-demo-server leaves refuge-demo-server healthy..."
compose_cmd stop bema-demo-server
compose_cmd exec -T refuge-demo-server wget -qO- http://127.0.0.1:8082/status >/dev/null
echo "Fault isolation verified."
