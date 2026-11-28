#!/usr/bin/env bash
# Feature: Patrol home smoke
# Scenario: The app launches on the maker collective
#   Given the demo flavor is neutral
#   When the Patrol home smoke runs
#   Then I see "Northstar Maker Collective"
#
# This script checks the wiring. A device run is `just patrol-android`.

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
PUBSPEC="${ROOT_DIR}/apps/demo/pubspec.yaml"
GRADLE="${ROOT_DIR}/apps/demo/android/app/build.gradle.kts"
NATIVE_TEST="${ROOT_DIR}/apps/demo/android/app/src/androidTest/java/com/refugesite/demo/MainActivityTest.java"
DART_TEST="${ROOT_DIR}/apps/demo/integration_test/home_smoke_test.dart"
FEATURE="${ROOT_DIR}/apps/demo/integration_test/home_smoke.feature"
JUSTFILE="${ROOT_DIR}/justfile"

require_file() {
  local path="$1"
  if [[ ! -f "$path" ]]; then
    echo "missing ${path#"${ROOT_DIR}/"}" >&2
    exit 1
  fi
}

require_file "$PUBSPEC"
require_file "$GRADLE"
require_file "$NATIVE_TEST"
require_file "$DART_TEST"
require_file "$FEATURE"
require_file "$JUSTFILE"

if ! grep -q 'patrol: 4.10.0' "$PUBSPEC"; then
  echo "pubspec is missing patrol 4.10.0" >&2
  exit 1
fi

if ! grep -q 'package_name: com.refugesite.demo' "$PUBSPEC"; then
  echo "pubspec patrol block is missing the demo package name" >&2
  exit 1
fi

if ! grep -q 'testInstrumentationRunner = "pl.leancode.patrol.PatrolJUnitRunner"' "$GRADLE"; then
  echo "Gradle is missing PatrolJUnitRunner" >&2
  exit 1
fi

if ! grep -q 'clearPackageData' "$GRADLE"; then
  echo "Gradle is missing clearPackageData" >&2
  exit 1
fi

if ! grep -q 'ANDROIDX_TEST_ORCHESTRATOR' "$GRADLE"; then
  echo "Gradle is missing the Android Test Orchestrator" >&2
  exit 1
fi

if ! grep -q 'androidx.test:orchestrator:1.5.1' "$GRADLE"; then
  echo "Gradle is missing the orchestrator test util" >&2
  exit 1
fi

if ! grep -q 'PatrolJUnitRunner' "$NATIVE_TEST"; then
  echo "MainActivityTest does not use PatrolJUnitRunner" >&2
  exit 1
fi

if ! grep -q "patrolTest(" "$DART_TEST"; then
  echo "home smoke test does not call patrolTest" >&2
  exit 1
fi

if ! grep -q 'Northstar Maker Collective' "$DART_TEST"; then
  echo "home smoke test does not look for the maker collective" >&2
  exit 1
fi

if ! grep -q 'Northstar Maker Collective' "$FEATURE"; then
  echo "feature file does not name the maker collective" >&2
  exit 1
fi

if ! grep -q '^patrol-doctor:' "$JUSTFILE"; then
  echo "justfile is missing patrol-doctor" >&2
  exit 1
fi

if ! grep -q 'patrol doctor' "$JUSTFILE"; then
  echo "patrol-doctor does not run patrol doctor" >&2
  exit 1
fi

if ! grep -q '^patrol-android:' "$JUSTFILE"; then
  echo "justfile is missing patrol-android" >&2
  exit 1
fi

if ! grep -q 'patrol test' "$JUSTFILE"; then
  echo "patrol-android does not run patrol test" >&2
  exit 1
fi

echo "demo patrol smoke wiring ok"
