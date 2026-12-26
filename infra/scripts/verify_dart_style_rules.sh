#!/usr/bin/env bash
# Feature: Dart style enforcement (full tree)
# Scenario: CI checks style across the entire Dart and Flutter codebase
#   Given the formatter page width is 100
#   And expression bodies are enabled
#   And the SDK constraint allows Dart 3.10 dot shorthands
#   When CI formats and analyzes
#   Then full-tree format and fatal-infos analysis run with no temporary bypass
#   And CodeRabbit is told not to comment on those deterministic Dart style nits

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

grep -q '\*\*/\*.dart' .coderabbit.yaml
grep -q 'expression body' .coderabbit.yaml
grep -q 'dot shorthand' .coderabbit.yaml
grep -q '100' .coderabbit.yaml
grep -q 'Do not comment on Dart 3.10 dot shorthand' .coderabbit.yaml
grep -q 'dart analyze' .coderabbit.yaml
grep -q 'dart format' .coderabbit.yaml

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
