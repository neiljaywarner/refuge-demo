#!/usr/bin/env bash
# Prove a backup restores: pull a set from R2 (or use a local set), verify its
# checksums, restore it into a THROWAWAY postgres:16-alpine container on an
# isolated network, then compare per-table row counts with the counts recorded
# at backup time and (unless SKIP_LIVE_COMPARE=1) with the live database.
# The live database is only ever READ (row counts). Prints PASS or FAIL.
#
# Usage:  restore_test_postgres.sh [daily|weekly] [SET_NAME]     # default: daily, newest
#         LOCAL_SET_DIR=/opt/refuge-demo/backups/2026-11-28 restore_test_postgres.sh
# Env: same R2_* variables as backup_postgres.sh (not needed with LOCAL_SET_DIR).
set -Eeuo pipefail

KIND="${1:-daily}"
SET_NAME="${2:-}"
BACKUP_PREFIX="${BACKUP_PREFIX:-pg}"
RCLONE_IMAGE="${RCLONE_IMAGE:-rclone/rclone:1.69.3}"
RCLONE_DOCKER_ARGS="${RCLONE_DOCKER_ARGS:-}"
SKIP_LIVE_COMPARE="${SKIP_LIVE_COMPARE:-0}"
SCRATCH="refuge-restore-scratch-$$"
NET="${SCRATCH}-net"
TMP="$(mktemp -d /tmp/refuge-restore.XXXXXX)"

log() { printf '%s restore-test: %s\n' "$(date -u +%FT%TZ)" "$*"; }
cleanup() { docker rm -f -v "${SCRATCH}" >/dev/null 2>&1 || true; docker network rm "${NET}" >/dev/null 2>&1 || true; rm -rf "${TMP}"; }
trap cleanup EXIT
trap 'log "FAIL (line $LINENO)"' ERR

if [[ -n "${LOCAL_SET_DIR:-}" ]]; then
  cp -R "${LOCAL_SET_DIR}/." "${TMP}/"
  SET_NAME="$(basename "${LOCAL_SET_DIR}")"
else
  : "${R2_ENDPOINT:?}" "${R2_ACCESS_KEY_ID:?}" "${R2_SECRET_ACCESS_KEY:?}" "${R2_BUCKET:?}"
  rclone_run() {
    # shellcheck disable=SC2086
    RCLONE_CONFIG_R2_ENDPOINT="${R2_ENDPOINT}" \
    RCLONE_CONFIG_R2_ACCESS_KEY_ID="${R2_ACCESS_KEY_ID}" \
    RCLONE_CONFIG_R2_SECRET_ACCESS_KEY="${R2_SECRET_ACCESS_KEY}" \
    docker run --rm ${RCLONE_DOCKER_ARGS} \
      -e RCLONE_CONFIG_R2_TYPE=s3 -e RCLONE_CONFIG_R2_PROVIDER=Cloudflare \
      -e RCLONE_CONFIG_R2_ENDPOINT \
      -e RCLONE_CONFIG_R2_ACCESS_KEY_ID \
      -e RCLONE_CONFIG_R2_SECRET_ACCESS_KEY \
      -e RCLONE_CONFIG_R2_NO_CHECK_BUCKET=true \
      -v "${TMP}:/data" "${RCLONE_IMAGE}" --contimeout 20s --timeout 2m --retries 2 --low-level-retries 3 "$@"
  }
  if [[ -z "${SET_NAME}" ]]; then
    SET_NAME="$(rclone_run lsf --dirs-only "R2:${R2_BUCKET}/${BACKUP_PREFIX}/${KIND}/" | sed 's#/$##' | sort | tail -n1)"
  fi
  [[ -n "${SET_NAME}" ]] || { log "no ${KIND} sets found in R2"; false; }
  log "downloading ${KIND}/${SET_NAME} from R2"
  rclone_run copy "R2:${R2_BUCKET}/${BACKUP_PREFIX}/${KIND}/${SET_NAME}" /data
fi

log "verifying checksums"
( cd "${TMP}" && sha256sum -c --quiet SHA256SUMS )

log "starting scratch postgres (isolated network, no published ports)"
docker network create --internal "${NET}" >/dev/null
SCRATCH_PW="$(head -c 24 /dev/urandom | base64 | tr -dc 'A-Za-z0-9')"
docker run -d --name "${SCRATCH}" --network "${NET}" -e POSTGRES_PASSWORD="${SCRATCH_PW}" \
  postgres:16-alpine >/dev/null
for _ in $(seq 1 60); do
  docker exec "${SCRATCH}" pg_isready -U postgres >/dev/null 2>&1 && break; sleep 1
done
sleep 3  # the image restarts once after init; wait for the final server
for _ in $(seq 1 30); do docker exec "${SCRATCH}" pg_isready -U postgres >/dev/null 2>&1 && break; sleep 1; done
sp() { docker exec -i "${SCRATCH}" "$@"; }

log "restoring roles (errors for roles that already exist, such as postgres, are expected)"
gunzip -c "${TMP}/globals.sql.gz" | sp psql -U postgres -q -d postgres >/dev/null 2>"${TMP}/globals.err" || true
if grep -v -E 'already exists|^$' "${TMP}/globals.err" | grep -qi error; then log "unexpected role errors"; false; fi

rowcounts() { # container, db
  docker exec -i "$1" psql -U postgres -d "$2" -At -F $'\t' -c "
    select table_schema||'.'||table_name,
           (xpath('/row/c/text()', query_to_xml(
             format('select count(*) as c from %I.%I', table_schema, table_name), false, true, '')))[1]::text
    from information_schema.tables
    where table_type = 'BASE TABLE' and table_schema not in ('pg_catalog','information_schema') order by 1;"
}
LIVE="$(docker ps -q --filter label=com.docker.compose.service=postgres | head -n1)"
FAILED=0
while read -r db <&3; do
  log "restoring ${db}"
  sp createdb -U postgres "${db}"
  sp pg_restore -U postgres -d "${db}" --exit-on-error < "${TMP}/${db}.dump"
  rowcounts "${SCRATCH}" "${db}" > "${TMP}/${db}.restored.tsv"
  if diff -u "${TMP}/${db}.rowcounts.tsv" "${TMP}/${db}.restored.tsv" >/dev/null; then
    log "  ${db}: restored counts match backup manifest ($(wc -l < "${TMP}/${db}.restored.tsv" | tr -d ' ') tables, $(awk -F'\t' '{s+=$2} END{print s+0}' "${TMP}/${db}.restored.tsv") rows)"
  else
    log "  ${db}: MISMATCH vs backup manifest"; diff -u "${TMP}/${db}.rowcounts.tsv" "${TMP}/${db}.restored.tsv" || true; FAILED=1
  fi
  if [[ "${SKIP_LIVE_COMPARE}" != "1" && -n "${LIVE}" ]]; then
    rowcounts "${LIVE}" "${db}" > "${TMP}/${db}.live.tsv" 2>/dev/null || true
    if diff -u "${TMP}/${db}.live.tsv" "${TMP}/${db}.restored.tsv" >/dev/null; then
      log "  ${db}: restored counts match LIVE database right now"
    else
      log "  ${db}: differs from live now (rows changed since the backup, or a real problem):"; diff -u "${TMP}/${db}.live.tsv" "${TMP}/${db}.restored.tsv" | head -20 || true
      [[ "${FAILED}" == "0" ]] && FAILED=2
    fi
  fi
done 3< "${TMP}/DATABASES"

if [[ "${FAILED}" == "0" ]]; then log "PASS set=${KIND:-local}/${SET_NAME}"; else log "FAIL code=${FAILED} (1 = does not match the backup itself, 2 = live data moved on)"; exit "${FAILED}"; fi
