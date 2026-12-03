#!/usr/bin/env bash
# Nightly off-box backup of every database in the demo Postgres 16 container to
# Cloudflare R2 (any S3-compatible store works). See docs/backups.md.
#
# What it does, in order:
#   1. pg_dumpall --globals-only (roles) + one pg_dump -Fc per database,
#      run INSIDE the postgres container (no DB port is ever exposed).
#   2. Writes SHA256SUMS and per-table row counts next to the dumps.
#   3. Uploads the set with rclone (pinned container image) and verifies it.
#   4. Only after a verified upload: prunes old sets (7 daily, 4 weekly).
#
# Config comes from the environment (systemd EnvironmentFile=/etc/refuge-demo/backup.env).
# Secrets are never printed. A failed run exits non-zero and pings HEALTHCHECK_URL/fail.
set -Eeuo pipefail

: "${R2_ENDPOINT:?R2_ENDPOINT is required}"
: "${R2_ACCESS_KEY_ID:?R2_ACCESS_KEY_ID is required}"
: "${R2_SECRET_ACCESS_KEY:?R2_SECRET_ACCESS_KEY is required}"
: "${R2_BUCKET:?R2_BUCKET is required}"

BACKUP_PREFIX="${BACKUP_PREFIX:-pg}"
DAILY_KEEP="${DAILY_KEEP:-7}"
WEEKLY_KEEP="${WEEKLY_KEEP:-4}"
STAGING_DIR="${STAGING_DIR:-/opt/refuge-demo/backups}"
LOCAL_KEEP="${LOCAL_KEEP:-2}"
RCLONE_IMAGE="${RCLONE_IMAGE:-rclone/rclone:1.69.3}"
# Test-only hook (for example `--network host` when pointing at a local MinIO).
RCLONE_DOCKER_ARGS="${RCLONE_DOCKER_ARGS:-}"
HEALTHCHECK_URL="${HEALTHCHECK_URL:-}"
SET_NAME="${SET_NAME:-$(date -u +%F)}"          # e.g. 2026-11-28
DOW="${BACKUP_DOW:-$(date -u +%u)}"              # 7 = Sunday (weekly copy)

log() { printf '%s backup: %s\n' "$(date -u +%FT%TZ)" "$*"; }
ping_hc() { [[ -n "${HEALTHCHECK_URL}" ]] && curl -fsS -m 10 --retry 3 -o /dev/null "${HEALTHCHECK_URL}$1" || true; }
on_error() { log "FAILED at line $1"; ping_hc /fail; }
trap 'on_error $LINENO' ERR
ping_hc /start

PG_CONTAINER="${PG_CONTAINER:-$(docker ps -q --filter label=com.docker.compose.service=postgres | head -n1)}"
[[ -n "${PG_CONTAINER}" ]] || { log "postgres container is not running"; false; }
pg() { docker exec -i "${PG_CONTAINER}" "$@"; }

# Exact per-table row counts for database $1 as "schema.table<TAB>count".
# If $2 is an exported snapshot id, counts are taken from that same snapshot as the dump.
rowcounts() {
  local pre="" post=""
  if [[ -n "${2:-}" ]]; then
    pre="BEGIN ISOLATION LEVEL REPEATABLE READ READ ONLY; SET TRANSACTION SNAPSHOT '$2';"
    post="COMMIT;"
  fi
  pg psql -U postgres -d "$1" -qAt -F $'\t' -v ON_ERROR_STOP=1 -c "${pre}
    select table_schema||'.'||table_name,
           (xpath('/row/c/text()', query_to_xml(
             format('select count(*) as c from %I.%I', table_schema, table_name),
             false, true, '')))[1]::text
    from information_schema.tables
    where table_type = 'BASE TABLE'
      and table_schema not in ('pg_catalog', 'information_schema')
    order by 1; ${post}"
}

rclone_run() {
  # Credentials go in by variable NAME (forwarded from this process's environment),
  # so values never appear in `docker run` arguments or /proc/<pid>/cmdline.
  # shellcheck disable=SC2086
  RCLONE_CONFIG_R2_ENDPOINT="${R2_ENDPOINT}" \
  RCLONE_CONFIG_R2_ACCESS_KEY_ID="${R2_ACCESS_KEY_ID}" \
  RCLONE_CONFIG_R2_SECRET_ACCESS_KEY="${R2_SECRET_ACCESS_KEY}" \
  docker run --rm ${RCLONE_DOCKER_ARGS} \
    -e RCLONE_CONFIG_R2_TYPE=s3 -e RCLONE_CONFIG_R2_PROVIDER=Cloudflare \
    -e RCLONE_CONFIG_R2_ENDPOINT \
    -e RCLONE_CONFIG_R2_ACCESS_KEY_ID \
    -e RCLONE_CONFIG_R2_SECRET_ACCESS_KEY \
    -e RCLONE_CONFIG_R2_ACL=private -e RCLONE_CONFIG_R2_NO_CHECK_BUCKET=true \
    -v "${STAGING_DIR}:/data" "${RCLONE_IMAGE}" --contimeout 20s --timeout 2m --retries 2 --low-level-retries 3 "$@"
}

# Keep the newest $2 date-named set directories under remote path $1.
# Only YYYY-MM-DD names count toward retention and only they are ever deleted.
prune() {
  local path="$1" keep="$2" listing d
  local -a old
  listing="$(rclone_run lsf --dirs-only "R2:${R2_BUCKET}/${path}/")" || {
    # A missing weekly/ folder before the first Sunday is normal; any other failure is not.
    rclone_run lsf "R2:${R2_BUCKET}/" >/dev/null || { log "cannot list ${path}"; return 1; }
    listing=""
  }
  mapfile -t old < <(printf '%s\n' "${listing}" | sed 's#/$##' | grep -E '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' | sort | head -n "-${keep}" || true)
  for d in "${old[@]}"; do
    log "pruning ${path}/${d}"
    rclone_run purge "R2:${R2_BUCKET}/${path}/${d}"
  done
}

umask 077
mkdir -p "${STAGING_DIR}"
WORK="${STAGING_DIR}/${SET_NAME}"
rm -rf "${WORK}"; mkdir -p "${WORK}"

log "dumping roles"
pg pg_dumpall -U postgres --globals-only | gzip -9 > "${WORK}/globals.sql.gz"

mapfile -t DBS < <(pg psql -U postgres -d postgres -At -c \
  "select datname from pg_database where not datistemplate and datname <> 'postgres' order by 1;")
[[ ${#DBS[@]} -gt 0 ]] || { log "no databases found"; false; }
for db in "${DBS[@]}"; do
  log "dumping ${db}"
  # One exported snapshot feeds both pg_dump and the row counts, so the manifest
  # matches the dump exactly even if the database is being written to.
  coproc SNAP { docker exec -i "${PG_CONTAINER}" psql -U postgres -d "${db}" -qAt -v ON_ERROR_STOP=1; }
  printf 'BEGIN ISOLATION LEVEL REPEATABLE READ READ ONLY;\nSELECT pg_export_snapshot();\n' >&"${SNAP[1]}"
  read -r -t 30 SNAP_ID <&"${SNAP[0]}" || { log "could not export a snapshot for ${db}"; false; }
  pg pg_dump -U postgres -Fc -Z 6 --snapshot="${SNAP_ID}" "${db}" > "${WORK}/${db}.dump"
  rowcounts "${db}" "${SNAP_ID}" > "${WORK}/${db}.rowcounts.tsv"
  printf 'ROLLBACK;\n\\q\n' >&"${SNAP[1]}"
  wait "${SNAP_PID}" 2>/dev/null || true
  [[ -s "${WORK}/${db}.dump" ]] || { log "empty dump for ${db}"; false; }
done
printf '%s\n' "${DBS[@]}" > "${WORK}/DATABASES"
( cd "${WORK}" && sha256sum -- * > SHA256SUMS.tmp && mv SHA256SUMS.tmp SHA256SUMS )

upload() {
  local dest="$1"
  rclone_run copy "/data/${SET_NAME}" "R2:${R2_BUCKET}/${dest}/${SET_NAME}"
  rclone_run check --one-way "/data/${SET_NAME}" "R2:${R2_BUCKET}/${dest}/${SET_NAME}"
}
log "uploading to ${BACKUP_PREFIX}/daily/${SET_NAME}"
upload "${BACKUP_PREFIX}/daily"
if [[ "${DOW}" == "7" ]]; then
  log "Sunday: also keeping as weekly"
  upload "${BACKUP_PREFIX}/weekly"
fi

prune "${BACKUP_PREFIX}/daily" "${DAILY_KEEP}"
prune "${BACKUP_PREFIX}/weekly" "${WEEKLY_KEEP}"

# Trim local staging copies, newest LOCAL_KEEP stay for a fast local restore.
mapfile -t LOCAL_OLD < <(find "${STAGING_DIR}" -mindepth 1 -maxdepth 1 -type d -name '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]' | sort | head -n "-${LOCAL_KEEP}")
for d in "${LOCAL_OLD[@]}"; do rm -rf -- "${d}"; done

SIZE="$(du -sh "${WORK}" | cut -f1)"
log "OK set=${SET_NAME} databases=${#DBS[@]} size=${SIZE}"
ping_hc ""
