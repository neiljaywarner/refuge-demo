#!/usr/bin/env bash
# Feature: Demo shell journeys
# Scenario: Visitor reads the featured Show & Tell post
#   Given the demo flavor is neutral
#   When the Patrol home smoke runs
#   Then it runs the three maker-collective journeys
#
# This script checks the wiring. A device run is `just patrol-android`.

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
PUBSPEC="${ROOT_DIR}/apps/demo/pubspec.yaml"
GRADLE="${ROOT_DIR}/apps/demo/android/app/build.gradle.kts"
NATIVE_TEST="${ROOT_DIR}/apps/demo/android/app/src/androidTest/java/com/refugesite/demo/MainActivityTest.java"
DART_TEST="${ROOT_DIR}/apps/demo/integration_test/home_smoke_test.dart"
JOURNEYS="${ROOT_DIR}/apps/demo/integration_test/journeys/maker_collective_journeys.dart"
ROBOT="${ROOT_DIR}/apps/demo/integration_test/robots/demo_shell_robot.dart"
WIDGET_FEATURE="${ROOT_DIR}/apps/demo/test/journeys/maker_journeys.feature"
WIDGET_TEST="${ROOT_DIR}/apps/demo/test/journeys/maker_journeys_test.dart"
DART_TEST_CONFIG="${ROOT_DIR}/dart_test.yaml"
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
require_file "$JOURNEYS"
require_file "$ROBOT"
require_file "$WIDGET_FEATURE"
require_file "$WIDGET_TEST"
require_file "$DART_TEST_CONFIG"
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

if ! grep -q 'registerMakerCollectiveJourneys' "$DART_TEST"; then
  echo "home smoke test does not register the journeys" >&2
  exit 1
fi

journey_count="$(grep -c 'patrolTest(' "$JOURNEYS")"
if [[ "$journey_count" -lt 3 ]]; then
  echo "expected at least 3 patrol journeys, found ${journey_count}" >&2
  exit 1
fi

if ! grep -q -F "tags: const ['journey'" "$JOURNEYS"; then
  echo "patrol journeys are missing the journey tag" >&2
  exit 1
fi

if ! grep -q 'DemoShellRobot' "$ROBOT"; then
  echo "demo shell robot is missing" >&2
  exit 1
fi

if ! grep -q 'journey:' "$DART_TEST_CONFIG"; then
  echo "dart_test.yaml does not declare the journey tag" >&2
  exit 1
fi

if ! grep -q 'Northstar Maker Collective' "$WIDGET_FEATURE"; then
  echo "journey feature does not name the maker collective" >&2
  exit 1
fi

if ! grep -q 'patrolWidgetTest(' "$WIDGET_TEST"; then
  echo "fast journey tests do not call patrolWidgetTest" >&2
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
