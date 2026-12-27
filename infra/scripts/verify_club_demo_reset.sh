#!/usr/bin/env bash
# Guard check for the club demo reset script. Does not touch a database.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SCRIPT="${ROOT_DIR}/infra/scripts/reset_club_demo.sh"

bash -n "${SCRIPT}"

if CLUB_DEMO_RESET_CONFIRM='' "${SCRIPT}" >/tmp/club-demo-reset-guard.out 2>/tmp/club-demo-reset-guard.err; then
  echo "reset_club_demo.sh ran without CLUB_DEMO_RESET_CONFIRM" >&2
  exit 1
fi

if ! grep -q 'Refusing to reset club demo data' /tmp/club-demo-reset-guard.err; then
  echo "reset_club_demo.sh did not explain the confirmation guard" >&2
  cat /tmp/club-demo-reset-guard.err >&2
  exit 1
fi

if CLUB_DEMO_RESET_CONFIRM=true "${SCRIPT}" >/tmp/club-demo-reset-guard.out 2>/tmp/club-demo-reset-guard.err; then
  echo "reset_club_demo.sh accepted a non-matching confirmation value" >&2
  exit 1
fi

echo "club demo reset guard ok"
