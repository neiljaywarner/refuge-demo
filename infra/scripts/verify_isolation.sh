#!/usr/bin/env bash
# Proves container, role, and database isolation between refuge-demo and bema-demo.
# Run in CI with ephemeral test secrets; tears down volumes cleanly on exit.

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
COMPOSE_FILE="${ROOT_DIR}/infra/compose.yaml"
TMP_ENV="$(mktemp)"

cleanup() {
  local exit_code=$?
  if [[ $exit_code -ne 0 ]]; then
    echo "=== Docker Compose Logs on Failure ===" >&2
    docker compose -f "$COMPOSE_FILE" --env-file "$TMP_ENV" logs --tail=80 >&2 || true
  fi
  docker compose -f "$COMPOSE_FILE" --env-file "$TMP_ENV" down -v --remove-orphans >/dev/null 2>&1 || true
  rm -f "$TMP_ENV"
}
trap cleanup EXIT

mkdir -p "${ROOT_DIR}/sites/demo" "${ROOT_DIR}/sites/bemademo"
[[ -f "${ROOT_DIR}/sites/demo/index.html" ]] || echo "<!doctype html><html><body>demo</body></html>" > "${ROOT_DIR}/sites/demo/index.html"
[[ -f "${ROOT_DIR}/sites/bemademo/index.html" ]] || echo "<!doctype html><html><body>bemademo</body></html>" > "${ROOT_DIR}/sites/bemademo/index.html"

cat > "$TMP_ENV" <<EOF
POSTGRES_SUPERUSER_PASSWORD=$(openssl rand -hex 16)
REFUGE_DEMO_DB_PASSWORD=$(openssl rand -hex 16)
BEMA_DEMO_DB_PASSWORD=$(openssl rand -hex 16)
REFUGE_DEMO_SESSION_SECRET=$(openssl rand -hex 24)
BEMA_DEMO_SESSION_SECRET=$(openssl rand -hex 24)
REFUGE_DEMO_SERVICE_SECRET=$(openssl rand -hex 16)
BEMA_DEMO_SERVICE_SECRET=$(openssl rand -hex 16)
DEMO_UNLOCK_CODE=ci-unlock
DEMO_ADMIN_RESET_TOKEN=$(openssl rand -hex 16)
EOF

# shellcheck source=/dev/null
source "$TMP_ENV"

echo "==> Starting isolated Postgres + dual Serverpod 4 containers..."
docker compose -f "$COMPOSE_FILE" --env-file "$TMP_ENV" up -d --build postgres refuge-demo-server bema-demo-server

for svc in refuge-demo-server bema-demo-server; do
  echo "==> Waiting for ${svc} health..."
  for _ in $(seq 1 30); do
    if docker compose -f "$COMPOSE_FILE" --env-file "$TMP_ENV" exec -T "$svc" wget -qO- http://127.0.0.1:8082/status; then
      echo ""
      break
    fi
    sleep 1
  done
done

echo "==> Checking /status isolation..."
refuge_status="$(docker compose -f "$COMPOSE_FILE" --env-file "$TMP_ENV" exec -T refuge-demo-server wget -qO- http://127.0.0.1:8082/status)"
bema_status="$(docker compose -f "$COMPOSE_FILE" --env-file "$TMP_ENV" exec -T bema-demo-server wget -qO- http://127.0.0.1:8082/status)"
echo "refuge-demo-server /status: ${refuge_status}"
echo "bema-demo-server /status:   ${bema_status}"
grep -q '"database":"refuge_demo"' <<<"$refuge_status"
grep -q '"database":"bema_demo"' <<<"$bema_status"

echo "==> Proving own-database access succeeds and cross-database access is denied..."
docker compose -f "$COMPOSE_FILE" --env-file "$TMP_ENV" exec -T -e PGPASSWORD="$REFUGE_DEMO_DB_PASSWORD" postgres \
  psql -h 127.0.0.1 -U refuge_demo_user -d refuge_demo -c 'SELECT 1;' >/dev/null
docker compose -f "$COMPOSE_FILE" --env-file "$TMP_ENV" exec -T -e PGPASSWORD="$BEMA_DEMO_DB_PASSWORD" postgres \
  psql -h 127.0.0.1 -U bema_demo_user -d bema_demo -c 'SELECT 1;' >/dev/null

if docker compose -f "$COMPOSE_FILE" --env-file "$TMP_ENV" exec -T -e PGPASSWORD="$REFUGE_DEMO_DB_PASSWORD" postgres \
  psql -h 127.0.0.1 -U refuge_demo_user -d bema_demo -c 'SELECT 1;' >/dev/null 2>&1; then
  echo "ERROR: refuge_demo_user was able to connect to bema_demo!" >&2
  exit 1
fi
if docker compose -f "$COMPOSE_FILE" --env-file "$TMP_ENV" exec -T -e PGPASSWORD="$BEMA_DEMO_DB_PASSWORD" postgres \
  psql -h 127.0.0.1 -U bema_demo_user -d refuge_demo -c 'SELECT 1;' >/dev/null 2>&1; then
  echo "ERROR: bema_demo_user was able to connect to refuge_demo!" >&2
  exit 1
fi
echo "Cross-DB access denied as expected for both roles."

echo "==> Proving stopping bema-demo-server leaves refuge-demo-server healthy..."
docker compose -f "$COMPOSE_FILE" --env-file "$TMP_ENV" stop bema-demo-server
docker compose -f "$COMPOSE_FILE" --env-file "$TMP_ENV" exec -T refuge-demo-server wget -qO- http://127.0.0.1:8082/status >/dev/null
echo "Fault isolation verified."
