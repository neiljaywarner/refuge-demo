#!/usr/bin/env bash
# Format or analyze only against Dart files changed since BASE_SHA.
# A full-tree restyle waits for the apply pull request. Until then, CI must
# not fail open pull requests for files they did not touch.
#
#   dart_changed_style.sh format <path-prefix>...
#   dart_changed_style.sh analyze <dart analyze args...>
#
# analyze still runs on the targets you pass. The lint
# prefer_expression_function_bodies is fatal only in changed Dart files.
# Every other diagnostic stays fatal.

set -euo pipefail

usage() {
  echo "usage: dart_changed_style.sh format <path-prefix>..." >&2
  echo "       dart_changed_style.sh analyze <dart analyze args>..." >&2
  exit 64
}

if [[ $# -lt 2 ]]; then
  usage
fi

mode="$1"
shift

changed_dart_files() {
  local base="$1"
  if [[ -z "$base" || "$base" =~ ^0+$ ]]; then
    return 0
  fi
  if ! git cat-file -e "${base}^{commit}" 2>/dev/null; then
    echo "Base commit is not in this clone: ${base}" >&2
    exit 1
  fi
  git diff --name-only --diff-filter=ACMR "${base}...HEAD" -- '*.dart'
}

format_changed() {
  local base="${BASE_SHA:-}"
  local -a files=()
  local path prefix
  while IFS= read -r path; do
    [[ -z "$path" ]] && continue
    for prefix in "$@"; do
      case "$path" in
        "$prefix" | "$prefix"/*)
          files+=("$path")
          break
          ;;
      esac
    done
  done < <(changed_dart_files "$base")

  if [[ ${#files[@]} -eq 0 ]]; then
    echo "No changed Dart files to format under: $*"
    exit 0
  fi

  echo "Format-checking ${#files[@]} changed Dart file(s)."
  dart format --output=none --set-exit-if-changed "${files[@]}"
}

analyze_targets() {
  local base="${BASE_SHA:-}"
  local prefix="${STYLE_PATH_PREFIX:-}"
  local output
  local status
  output="$(mktemp)"
  set +e
  dart analyze --fatal-infos --format machine "$@" >"$output"
  status=$?
  set -e
  if [[ "$status" -eq 0 ]]; then
    rm -f "$output"
    exit 0
  fi

  BASE_SHA="$base" STYLE_PATH_PREFIX="$prefix" python3 - "$output" <<'PY'
import os
import subprocess
import sys

report = sys.argv[1]
base = os.environ.get("BASE_SHA", "")
prefix = os.environ.get("STYLE_PATH_PREFIX", "").strip("/")
root = subprocess.check_output(
    ["git", "rev-parse", "--show-toplevel"], text=True
).strip()
changed = set()
if base and set(base) != {"0"}:
    listed = subprocess.check_output(
        [
            "git",
            "diff",
            "--name-only",
            "--diff-filter=ACMR",
            f"{base}...HEAD",
            "--",
            "*.dart",
        ],
        text=True,
    )
    changed = {line.strip() for line in listed.splitlines() if line.strip()}

def repo_path(file_path: str) -> str:
    path = file_path
    if path.startswith(root + "/"):
        path = path[len(root) + 1 :]
    if prefix and not path.startswith(prefix + "/") and not path.startswith("/"):
        path = f"{prefix}/{path}"
    return path

kept = []
with open(report, encoding="utf-8") as handle:
    for raw in handle:
        line = raw.rstrip("\n")
        if not line.strip():
            continue
        parts = line.split("|")
        if len(parts) < 4:
            kept.append(line)
            continue
        code = parts[2]
        normalized = repo_path(parts[3])
        if code in {
            "PREFER_EXPRESSION_FUNCTION_BODIES",
            "prefer_expression_function_bodies",
        } and normalized not in changed:
            continue
        kept.append(line)

if kept:
    sys.stderr.write("\n".join(kept) + "\n")
    sys.exit(1)
print("Analyze passed. Expression-body notes on untouched files were ignored.")
PY
  rm -f "$output"
}

case "$mode" in
  format) format_changed "$@" ;;
  analyze) analyze_targets "$@" ;;
  *) usage ;;
esac
