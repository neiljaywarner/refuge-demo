#!/usr/bin/env bash
# Feature: Dart style enforcement
# Scenario: CI checks style only on Dart files this change touches
#   Given the formatter page width is 100
#   And expression bodies are enabled
#   And the SDK constraint allows Dart 3.10 dot shorthands
#   When CI formats and analyzes
#   Then it does not format the whole tree

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT_DIR"

grep -q 'page_width: 100' analysis_options.yaml
grep -q 'prefer_expression_function_bodies: true' analysis_options.yaml

for spec in pubspec.yaml packages/refuge_core/pubspec.yaml packages/refuge_ui/pubspec.yaml apps/demo/pubspec.yaml server/refuge_demo_server/pubspec.yaml; do
  if ! grep -Eq 'sdk: \^3\.(1[0-9]|[2-9][0-9])\.' "$spec"; then
    echo "SDK constraint in $spec is below 3.10" >&2
    exit 1
  fi
done

grep -q '\*\*/\*.dart' .coderabbit.yaml
grep -q 'expression body' .coderabbit.yaml
grep -q 'dot shorthand' .coderabbit.yaml
grep -q '100' .coderabbit.yaml

grep -q 'expression body' AGENTS.md
grep -q 'dot shorthand' AGENTS.md
grep -q '100' AGENTS.md

grep -q 'dart_changed_style.sh format' .github/workflows/ci.yml
grep -q 'dart_changed_style.sh analyze' .github/workflows/ci.yml

if grep -n 'dart format --output=none --set-exit-if-changed' .github/workflows/ci.yml; then
  echo "CI still format-checks a whole tree" >&2
  exit 1
fi

echo "dart style enforcement wiring ok"
