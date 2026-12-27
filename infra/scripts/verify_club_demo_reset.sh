#!/usr/bin/env bash
# Guard check for the club demo reset script. Does not touch a database.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SCRIPT="${ROOT_DIR}/infra/scripts/reset_club_demo.sh"
WORKDIR="$(mktemp -d)"
trap 'rm -rf "${WORKDIR}"' EXIT

STUB_BIN="${WORKDIR}/bin"
mkdir -p "${STUB_BIN}"
cat > "${STUB_BIN}/docker" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
mode="${DOCKER_STUB_MODE:-refuse}"
log="${DOCKER_STUB_LOG:-/dev/null}"
printf '%s\n' "$*" >> "${log}"

if [[ "${1:-}" == "compose" && "${2:-}" == "version" ]]; then
  if [[ "${mode}" == "compose-none" || "${mode}" == "compose-many" || "${mode}" == "compose-one" ]]; then
    exit 0
  fi
  exit 1
fi

if [[ "${1:-}" == "compose" ]]; then
  case "${mode}" in
    compose-none) exit 0 ;;
    compose-one) echo "cid-one"; exit 0 ;;
    compose-many) printf 'cid-a\ncid-b\n'; exit 0 ;;
    *) echo "docker compose stub should not run" >&2; exit 99 ;;
  esac
fi

if [[ "${1:-}" == "ps" ]]; then
  case "${mode}" in
    label-none) exit 0 ;;
    label-one) echo "cid-label"; exit 0 ;;
    label-many) printf 'cid-a\ncid-b\n'; exit 0 ;;
    *) echo "docker ps stub should not run" >&2; exit 99 ;;
  esac
fi

if [[ "${1:-}" == "exec" ]]; then
  if [[ "${mode}" == "exec-ok" ]]; then
    cat >/dev/null
    exit 0
  fi
  echo "docker exec stub should not run" >&2
  exit 99
fi

echo "unexpected docker invocation: $*" >&2
exit 99
EOF
chmod +x "${STUB_BIN}/docker"

export PATH="${STUB_BIN}:${PATH}"
export DOCKER_STUB_LOG="${WORKDIR}/docker.log"
unset CLUB_DEMO_RESET_DB PGDATABASE PG_CONTAINER COMPOSE_PROJECT_NAME || true

bash -n "${SCRIPT}"

expect_refuse() {
  local label="$1"
  local pattern="$2"
  shift 2
  : > "${DOCKER_STUB_LOG}"
  if "$@" "${SCRIPT}" >"${WORKDIR}/out" 2>"${WORKDIR}/err"; then
    echo "reset_club_demo.sh ran during ${label}" >&2
    exit 1
  fi
  if ! grep -q "${pattern}" "${WORKDIR}/err"; then
    echo "reset_club_demo.sh did not print the expected refusal for ${label}" >&2
    cat "${WORKDIR}/err" >&2
    exit 1
  fi
  if grep -q 'exec ' "${DOCKER_STUB_LOG}"; then
    echo "reset_club_demo.sh reached docker exec during ${label}" >&2
    cat "${DOCKER_STUB_LOG}" >&2
    exit 1
  fi
}

expect_refuse "missing confirmation" "Refusing to reset club demo data" \
  env CLUB_DEMO_RESET_CONFIRM=''

expect_refuse "CONFIRM=true" "Refusing to reset club demo data" \
  env CLUB_DEMO_RESET_CONFIRM=true

expect_refuse "missing database name" "set CLUB_DEMO_RESET_DB or PGDATABASE" \
  env CLUB_DEMO_RESET_CONFIRM=reset-club-demo

expect_refuse "zero compose matches" "found 0 postgres container" \
  env DOCKER_STUB_MODE=compose-none CLUB_DEMO_RESET_CONFIRM=reset-club-demo \
  CLUB_DEMO_RESET_DB=refuge_club_test

expect_refuse "multiple compose matches" "found 2 postgres container" \
  env DOCKER_STUB_MODE=compose-many CLUB_DEMO_RESET_CONFIRM=reset-club-demo \
  CLUB_DEMO_RESET_DB=refuge_club_test

expect_refuse "unscoped label lookup without project" "Set PG_CONTAINER" \
  env DOCKER_STUB_MODE=label-one CLUB_DEMO_RESET_CONFIRM=reset-club-demo \
  CLUB_DEMO_RESET_DB=refuge_club_test

expect_refuse "zero project-label matches" "found 0 postgres container" \
  env DOCKER_STUB_MODE=label-none COMPOSE_PROJECT_NAME=infra \
  CLUB_DEMO_RESET_CONFIRM=reset-club-demo CLUB_DEMO_RESET_DB=refuge_club_test

expect_refuse "multiple project-label matches" "found 2 postgres container" \
  env DOCKER_STUB_MODE=label-many COMPOSE_PROJECT_NAME=infra \
  CLUB_DEMO_RESET_CONFIRM=reset-club-demo CLUB_DEMO_RESET_DB=refuge_club_test

: > "${DOCKER_STUB_LOG}"
if ! env DOCKER_STUB_MODE=exec-ok PG_CONTAINER=explicit-pg \
  CLUB_DEMO_RESET_CONFIRM=reset-club-demo CLUB_DEMO_RESET_DB=refuge_club_test \
  "${SCRIPT}" >"${WORKDIR}/out" 2>"${WORKDIR}/err"; then
  echo "reset_club_demo.sh rejected an explicit PG_CONTAINER override" >&2
  cat "${WORKDIR}/err" >&2
  exit 1
fi
if ! grep -q 'exec -i explicit-pg' "${DOCKER_STUB_LOG}"; then
  echo "reset_club_demo.sh did not use the explicit PG_CONTAINER override" >&2
  cat "${DOCKER_STUB_LOG}" >&2
  exit 1
fi
if grep -Eq '(^| )ps( |$)|compose .* ps' "${DOCKER_STUB_LOG}"; then
  echo "reset_club_demo.sh discovered a container despite PG_CONTAINER" >&2
  cat "${DOCKER_STUB_LOG}" >&2
  exit 1
fi

echo "club demo reset guard ok"
