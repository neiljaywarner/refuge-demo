#!/usr/bin/env bash
# Fails if a Flutter web build shipped without the Material icon font.
# Usage: bash infra/scripts/verify_demo_web_fonts.sh [apps/demo/build/web]
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
WEB_DIR="${1:-${ROOT_DIR}/apps/demo/build/web}"
MANIFEST="${WEB_DIR}/assets/FontManifest.json"

if [[ ! -f "${MANIFEST}" ]]; then
  echo "ERROR: ${MANIFEST} is missing. Build the demo web app first." >&2
  exit 1
fi

if [[ "$(tr -d '[:space:]' < "${MANIFEST}")" == "[]" ]]; then
  echo "ERROR: FontManifest.json is empty ([]). The Material icon font was not shipped." >&2
  echo "Set flutter.uses-material-design: true in apps/demo/pubspec.yaml and rebuild." >&2
  exit 1
fi

if ! grep -q 'MaterialIcons' "${MANIFEST}"; then
  echo "ERROR: FontManifest.json does not register MaterialIcons:" >&2
  cat "${MANIFEST}" >&2
  exit 1
fi

font=""
while IFS= read -r path; do
  if [[ -f "${WEB_DIR}/assets/${path}" ]]; then
    font="${WEB_DIR}/assets/${path}"
    break
  fi
done < <(grep -oE 'fonts/MaterialIcons[^"]+' "${MANIFEST}" || true)

if [[ -z "${font}" ]]; then
  echo "ERROR: MaterialIcons font file listed in FontManifest.json was not found under ${WEB_DIR}/assets." >&2
  cat "${MANIFEST}" >&2
  exit 1
fi

echo "ok: Material icon font present at ${font}"
