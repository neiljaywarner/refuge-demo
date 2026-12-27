#!/usr/bin/env bash
# Feature: Dart style enforcement (full tree)
# Scenario: Mechanical Dart style stays on local format, analyze, and pre-push
#   Given the formatter page width is 100
#   And expression bodies are enabled
#   And the SDK constraint allows Dart 3.10 dot shorthands
#   When CI formats and analyzes
#   Then full-tree format and fatal-infos analysis run with no temporary bypass
#   And CodeRabbit is not asked to comment on those deterministic Dart style nits
#   And .githooks/pre-push runs dart format and dart analyze before push

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT_DIR"

grep -q 'page_width: 100' analysis_options.yaml
grep -q 'prefer_expression_function_bodies: true' analysis_options.yaml

for spec in pubspec.yaml packages/refuge_core/pubspec.yaml packages/refuge_course_video/pubspec.yaml packages/refuge_ui/pubspec.yaml apps/demo/pubspec.yaml server/refuge_demo_server/pubspec.yaml; do
  if ! grep -Eq 'sdk: \^3\.(1[0-9]|[2-9][0-9])\.' "$spec"; then
    echo "SDK constraint in $spec is below 3.10" >&2
    exit 1
  fi
done

if grep -Eq 'expression body|dot shorthand|line length over 100|Do not comment on Dart 3.10' .coderabbit.yaml; then
  echo "CodeRabbit still has mechanical Dart style instructions" >&2
  exit 1
fi

grep -q 'substantive bugs' .coderabbit.yaml
grep -q 'path_filters:' .coderabbit.yaml

if [[ ! -x .githooks/pre-push ]]; then
  echo ".githooks/pre-push is missing or not executable" >&2
  exit 1
fi

grep -q 'dart format --output=none --set-exit-if-changed' .githooks/pre-push
grep -q 'dart analyze' .githooks/pre-push

grep -q 'expression body' AGENTS.md
grep -q 'dot shorthand' AGENTS.md
grep -q '100' AGENTS.md

grep -q 'dart format --output=none --set-exit-if-changed' .github/workflows/ci.yml
grep -q 'dart analyze --fatal-infos' .github/workflows/ci.yml

if grep -n 'dart_changed_style.sh' .github/workflows/ci.yml justfile; then
  echo "Temporary changed-file style helper is still referenced" >&2
  exit 1
fi

if [[ -e infra/scripts/dart_changed_style.sh ]]; then
  echo "Temporary infra/scripts/dart_changed_style.sh still exists" >&2
  exit 1
fi

echo "dart style enforcement wiring ok"
