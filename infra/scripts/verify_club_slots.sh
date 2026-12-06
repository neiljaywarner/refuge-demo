#!/usr/bin/env bash
# Proves Cedar Hollow tee times persist in Postgres: five signups on one
# slot return four 200s and one 409, and two racing signups never exceed 4.
# Starts disposable Postgres in Docker unless an isolated test DB is supplied.

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SERVER_DIR="${ROOT_DIR}/server/refuge_demo_server"
DB_NAME="refuge_club_test"
DB_USER="refuge_club_test"
DB_PASS="${CLUB_TEST_DB_PASSWORD:-$(openssl rand -hex 16)}"
DB_HOST="127.0.0.1"
DB_PORT="${CLUB_TEST_DB_PORT:-}"
CONTAINER_NAME=""
SERVER_PID=""
WORK_DIR="$(mktemp -d)"

cleanup() {
  local exit_code=$?
  if [[ -n "$SERVER_PID" ]]; then
    kill "$SERVER_PID" >/dev/null 2>&1 || true
    wait "$SERVER_PID" >/dev/null 2>&1 || true
  fi
  if [[ -n "$CONTAINER_NAME" ]]; then
    docker rm -f "$CONTAINER_NAME" >/dev/null 2>&1 || true
  fi
  if [[ $exit_code -ne 0 && -f "${WORK_DIR}/server.log" ]]; then
    echo "=== club server log ===" >&2
    tail -80 "${WORK_DIR}/server.log" >&2 || true
  fi
  rm -rf "$WORK_DIR"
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

if [[ -z "$DB_PORT" ]]; then start_docker_postgres; fi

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
) >"${WORK_DIR}/server.log" 2>&1 &
SERVER_PID=$!

ready=""
for _ in $(seq 1 60); do
  if curl -fsS "http://127.0.0.1:8082/status" >"${WORK_DIR}/status.json" 2>/dev/null; then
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
grep -q '"status":"ok"' "${WORK_DIR}/status.json"
curl -fsS "http://127.0.0.1:8082/api/v1/snapshot" | grep -q '"personas"'

signup() {
  local client_id="$1"
  local slot_id="$2"
  curl -sS -o "${WORK_DIR}/body-${client_id}.json" -w '%{http_code}' \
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
grep -q '"error":"full"' "${WORK_DIR}/body-curl-5.json"

echo "==> Two racing signups for the last 7:40 AM spot"
for i in 1 2 3; do
  code="$(signup "race-seed-$i" "cedar-0740")"
  [[ "$code" == "200" ]]
done
signup "race-a" "cedar-0740" >"${WORK_DIR}/race-a.txt" &
pid_a=$!
signup "race-b" "cedar-0740" >"${WORK_DIR}/race-b.txt" &
pid_b=$!
wait "$pid_a"
wait "$pid_b"
code_a="$(tr -d '[:space:]' < "${WORK_DIR}/race-a.txt")"
code_b="$(tr -d '[:space:]' < "${WORK_DIR}/race-b.txt")"
echo "race status codes: ${code_a} ${code_b}"
if [[ "$code_a $code_b" != "200 409" && "$code_a $code_b" != "409 200" ]]; then
  echo "ERROR: racing signups returned ${code_a} and ${code_b}" >&2
  exit 1
fi

club_signup() {
  local club="$1"
  local client_id="$2"
  local slot_id="$3"
  curl -sS -o /dev/null -w '%{http_code}' \
    -X POST -H 'Content-Type: application/json' \
    -d "{\"clientId\":\"${client_id}\",\"displayName\":\"Runner ${client_id}\"}" \
    "http://127.0.0.1:8082/api/v1/clubs/${club}/slots/${slot_id}/signup"
}

echo "==> Lakeside Saturday pace groups"
curl -fsS "http://127.0.0.1:8082/api/v1/clubs/lakeside-saturday/slots" \
  > "${WORK_DIR}/run-slots.json"
python3 - "${WORK_DIR}/run-slots.json" <<'PY'
import json
import sys
slots = json.load(open(sys.argv[1]))["slots"]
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

curl -fsS "http://127.0.0.1:8082/api/v1/clubs/lakeside-saturday/slots" \
  > "${WORK_DIR}/run-slots.json"
python3 - "${WORK_DIR}/run-slots.json" <<'PY'
import json
import sys
slots = {slot["id"]: slot for slot in json.load(open(sys.argv[1]))["slots"]}
assert slots["lakeside-sat-easy"]["count"] == 1
assert slots["lakeside-sat-steady"]["count"] == 1
assert slots["lakeside-sat-easy"]["signups"][0]["displayName"] == "Runner run-b"
assert slots["lakeside-sat-steady"]["signups"][0]["displayName"] == "Runner run-a"
assert all("clientId" not in signup for slot in slots.values() for signup in slot["signups"])
print("lakeside counts and anonymous guest isolation ok")
PY

curl -fsS -H 'X-Club-Guest: run-a' \
  "http://127.0.0.1:8082/api/v1/clubs/lakeside-saturday/slots" |
  python3 -c 'import json,sys; slots=json.load(sys.stdin)["slots"]; assert [guest["clientId"] for slot in slots for guest in slot["signups"] if "clientId" in guest] == ["run-a"]'
wrong_club="$(curl -sS -o /dev/null -w '%{http_code}' \
  -X DELETE -H 'Content-Type: application/json' -d '{"clientId":"race-a"}' \
  "http://127.0.0.1:8082/api/v1/clubs/lakeside-saturday/slots/cedar-0740/signup")"
[[ "$wrong_club" == "404" ]]
curl -fsS "http://127.0.0.1:8082/api/v1/clubs/cedar-hollow/slots" |
  python3 -c 'import json,sys; assert next(slot for slot in json.load(sys.stdin)["slots"] if slot["id"] == "cedar-0740")["count"] == 4'

echo "club slots round ok"
