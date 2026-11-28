#!/usr/bin/env bash
# Proves Cedar Hollow tee times persist in Postgres: five signups on one
# slot return four 200s and one 409, and two racing signups never exceed 4.
# Uses a local Postgres when one is already listening, otherwise Docker.

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SERVER_DIR="${ROOT_DIR}/server/refuge_demo_server"
DB_NAME="refuge_club_test"
DB_USER="refuge_club_test"
DB_PASS=$(openssl rand -hex 16)
DB_HOST="127.0.0.1"
DB_PORT="5432"
CONTAINER_NAME=""
SERVER_PID=""

cleanup() {
  local exit_code=$?
  if [[ -n "$SERVER_PID" ]]; then
    kill "$SERVER_PID" >/dev/null 2>&1 || true
    wait "$SERVER_PID" >/dev/null 2>&1 || true
  fi
  if [[ -n "$CONTAINER_NAME" ]]; then
    docker rm -f "$CONTAINER_NAME" >/dev/null 2>&1 || true
  fi
  if [[ $exit_code -ne 0 && -f /tmp/refuge_club_server.log ]]; then
    echo "=== club server log ===" >&2
    tail -80 /tmp/refuge_club_server.log >&2 || true
  fi
  exit "$exit_code"
}
trap cleanup EXIT

start_docker_postgres() {
  CONTAINER_NAME="refuge_club_pg_$$"
  docker run -d --name "$CONTAINER_NAME" \
    -e POSTGRES_PASSWORD="$DB_PASS" \
    -e POSTGRES_USER="$DB_USER" \
    -e POSTGRES_DB="$DB_NAME" \
    -p "127.0.0.1::5432" \
    postgres:16-alpine >/dev/null
  local published
  published="$(docker port "$CONTAINER_NAME" 5432/tcp | head -n1)"
  DB_PORT="${published##*:}"
  for _ in $(seq 1 30); do
    if docker exec "$CONTAINER_NAME" pg_isready -U "$DB_USER" -d "$DB_NAME" >/dev/null 2>&1; then
      return 0
    fi
    sleep 1
  done
  echo "ERROR: docker postgres did not become ready" >&2
  exit 1
}

start_local_postgres() {
  sudo -u postgres psql -v ON_ERROR_STOP=1 <<SQL
DO \$\$
BEGIN
  IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = '${DB_USER}') THEN
    CREATE ROLE ${DB_USER} LOGIN PASSWORD '${DB_PASS}';
  ELSE
    ALTER ROLE ${DB_USER} WITH LOGIN PASSWORD '${DB_PASS}';
  END IF;
END
\$\$;
SQL
  if ! sudo -u postgres psql -tAc "SELECT 1 FROM pg_database WHERE datname = '${DB_NAME}'" | grep -q 1; then
    sudo -u postgres createdb -O "$DB_USER" "$DB_NAME"
  fi
}

if command -v pg_isready >/dev/null 2>&1 && pg_isready -h 127.0.0.1 -p 5432 >/dev/null 2>&1; then
  start_local_postgres
elif command -v docker >/dev/null 2>&1; then
  start_docker_postgres
else
  echo "ERROR: need local Postgres on 127.0.0.1:5432 or docker" >&2
  exit 1
fi

export CLUB_TEST_DB_HOST="$DB_HOST"
export CLUB_TEST_DB_PORT="$DB_PORT"
export CLUB_TEST_DB_NAME="$DB_NAME"
export CLUB_TEST_DB_USER="$DB_USER"
export CLUB_TEST_DB_PASSWORD="$DB_PASS"
export APP_FLAVOR="demo"
export APP_DISPLAY_NAME="Refuge Demo"
export SERVERPOD_DATABASE_HOST="$DB_HOST"
export SERVERPOD_DATABASE_PORT="$DB_PORT"
export SERVERPOD_DATABASE_NAME="$DB_NAME"
export SERVERPOD_DATABASE_USER="$DB_USER"
export SERVERPOD_DATABASE_PASSWORD="$DB_PASS"
export SERVERPOD_DATABASE_REQUIRE_SSL="false"
SERVERPOD_SERVICE_SECRET=$(openssl rand -hex 24)
export SERVERPOD_SERVICE_SECRET
export SERVERPOD_REDIS_ENABLED="false"
export SERVERPOD_FUTURE_CALL_ENABLED="false"
export SERVERPOD_SESSION_PERSISTENT_LOG_ENABLED="false"

echo "==> Dart tests against Postgres ${DB_HOST}:${DB_PORT}/${DB_NAME}"
(
  cd "$SERVER_DIR"
  dart test test/club_slots_test.dart
)

echo "==> Starting the demo server for curl signups"
(
  cd "$SERVER_DIR"
  dart run bin/main.dart --mode=production --role=monolith
) >/tmp/refuge_club_server.log 2>&1 &
SERVER_PID=$!

ready=""
for _ in $(seq 1 60); do
  if curl -fsS "http://127.0.0.1:8082/status" >/tmp/refuge_club_status.json 2>/dev/null; then
    ready="yes"
    break
  fi
  if ! kill -0 "$SERVER_PID" >/dev/null 2>&1; then
    break
  fi
  sleep 1
done
if [[ -z "$ready" ]]; then
  echo "ERROR: demo server did not serve /status" >&2
  exit 1
fi
grep -q '"status":"ok"' /tmp/refuge_club_status.json
curl -fsS "http://127.0.0.1:8082/api/v1/snapshot" | grep -q '"personas"'

# The dart test deletes signups. Clear again so the curl proof starts empty.
if [[ -n "$CONTAINER_NAME" ]]; then
  docker exec -e PGPASSWORD="$DB_PASS" "$CONTAINER_NAME" \
    psql -U "$DB_USER" -d "$DB_NAME" -c 'DELETE FROM club_signups;' >/dev/null
else
  PGPASSWORD="$DB_PASS" psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" \
    -c 'DELETE FROM club_signups;' >/dev/null
fi

signup() {
  local client_id="$1"
  local slot_id="$2"
  curl -sS -o /tmp/refuge_club_body.json -w '%{http_code}' \
    -X POST -H 'Content-Type: application/json' \
    -d "{\"clientId\":\"${client_id}\",\"displayName\":\"Curl ${client_id}\"}" \
    "http://127.0.0.1:8082/api/v1/clubs/cedar-hollow/slots/${slot_id}/signup"
}

echo "==> Five signups on 8:00 AM"
codes=""
for i in 1 2 3 4 5; do
  code="$(signup "curl-$i" "cedar-0800")"
  codes="${codes}${code} "
done
echo "status codes: ${codes}"
[[ "$codes" == "200 200 200 200 409 " ]]
grep -q '"error":"full"' /tmp/refuge_club_body.json

echo "==> Two racing signups for the last 7:40 AM spot"
for i in 1 2 3; do
  code="$(signup "race-seed-$i" "cedar-0740")"
  [[ "$code" == "200" ]]
done
signup "race-a" "cedar-0740" >/tmp/refuge_club_race_a.txt &
pid_a=$!
signup "race-b" "cedar-0740" >/tmp/refuge_club_race_b.txt &
pid_b=$!
wait "$pid_a"
wait "$pid_b"
code_a="$(tr -d '[:space:]' < /tmp/refuge_club_race_a.txt)"
code_b="$(tr -d '[:space:]' < /tmp/refuge_club_race_b.txt)"
echo "race status codes: ${code_a} ${code_b}"
if [[ "$code_a $code_b" != "200 409" && "$code_a $code_b" != "409 200" ]]; then
  echo "ERROR: racing signups returned ${code_a} and ${code_b}" >&2
  exit 1
fi

if [[ -n "$CONTAINER_NAME" ]]; then
  count="$(docker exec -e PGPASSWORD="$DB_PASS" "$CONTAINER_NAME" \
    psql -tAc "SELECT COUNT(*) FROM club_signups WHERE slot_id = 'cedar-0740'" \
    -U "$DB_USER" -d "$DB_NAME" | tr -d '[:space:]')"
else
  count="$(PGPASSWORD="$DB_PASS" psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" \
    -tAc "SELECT COUNT(*) FROM club_signups WHERE slot_id = 'cedar-0740'" | tr -d '[:space:]')"
fi
[[ "$count" == "4" ]]

club_signup() {
  local club="$1"
  local client_id="$2"
  local slot_id="$3"
  curl -sS -o /tmp/refuge_run_body.json -w '%{http_code}' \
    -X POST -H 'Content-Type: application/json' \
    -d "{\"clientId\":\"${client_id}\",\"displayName\":\"Runner ${client_id}\"}" \
    "http://127.0.0.1:8082/api/v1/clubs/${club}/slots/${slot_id}/signup"
}

echo "==> Lakeside Saturday pace groups"
curl -fsS "http://127.0.0.1:8082/api/v1/clubs/lakeside-saturday/slots" \
  > /tmp/refuge_run_slots.json
python3 - <<'PY'
import json
slots = json.load(open("/tmp/refuge_run_slots.json"))["slots"]
ids = [slot["id"] for slot in slots]
assert ids == ["lakeside-sat-easy", "lakeside-sat-steady", "lakeside-sat-fast"], ids
assert all(slot["capacity"] is None for slot in slots)
assert slots[0]["label"] == "Easy · 11:00+ /mi"
assert all(slot["count"] == 0 for slot in slots)
print("lakeside seed ok")
PY

code_a="$(club_signup lakeside-saturday run-a lakeside-sat-easy)"
code_b="$(club_signup lakeside-saturday run-b lakeside-sat-easy)"
code_move="$(club_signup lakeside-saturday run-a lakeside-sat-steady)"
echo "lakeside status codes: ${code_a} ${code_b} ${code_move}"
[[ "$code_a $code_b $code_move" == "200 200 200" ]]

if [[ -n "$CONTAINER_NAME" ]]; then
  sql_count() {
    docker exec -e PGPASSWORD="$DB_PASS" "$CONTAINER_NAME" \
      psql -tAc "$1" -U "$DB_USER" -d "$DB_NAME" | tr -d '[:space:]'
  }
else
  sql_count() {
    PGPASSWORD="$DB_PASS" psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" \
      -tAc "$1" | tr -d '[:space:]'
  }
fi
easy_db="$(sql_count "SELECT COUNT(*) FROM club_signups WHERE slot_id = 'lakeside-sat-easy'")"
steady_db="$(sql_count "SELECT COUNT(*) FROM club_signups WHERE slot_id = 'lakeside-sat-steady'")"
[[ "$easy_db" == "1" ]]
[[ "$steady_db" == "1" ]]

curl -fsS "http://127.0.0.1:8082/api/v1/clubs/lakeside-saturday/slots" \
  > /tmp/refuge_run_slots.json
python3 - <<'PY'
import json
slots = {slot["id"]: slot for slot in json.load(open("/tmp/refuge_run_slots.json"))["slots"]}
assert slots["lakeside-sat-easy"]["count"] == 1
assert slots["lakeside-sat-steady"]["count"] == 1
assert slots["lakeside-sat-easy"]["signups"][0]["clientId"] == "run-b"
assert slots["lakeside-sat-steady"]["signups"][0]["clientId"] == "run-a"
print("lakeside count matches db")
PY

echo "club slots round ok"
