#!/usr/bin/env bash
# Feature: Demo Android Gradle project
# Scenario: The wrapper is present and not gitignored
#   Given the neutral demo app
#   When the Android Gradle project is checked out
#   Then apps/demo/android/gradlew is executable
#   And the wrapper properties name a Gradle distribution
#   And git does not ignore that wrapper

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
ANDROID_DIR="${ROOT_DIR}/apps/demo/android"

require_file() {
  local path="$1"
  if [[ ! -f "$path" ]]; then
    echo "missing ${path#"${ROOT_DIR}/"}" >&2
    exit 1
  fi
}

require_file "${ANDROID_DIR}/settings.gradle.kts"
require_file "${ANDROID_DIR}/build.gradle.kts"
require_file "${ANDROID_DIR}/gradle.properties"
require_file "${ANDROID_DIR}/gradle/wrapper/gradle-wrapper.properties"
require_file "${ANDROID_DIR}/gradlew"
require_file "${ANDROID_DIR}/gradle/wrapper/gradle-wrapper.jar"

if [[ ! -x "${ANDROID_DIR}/gradlew" ]]; then
  echo "apps/demo/android/gradlew is not executable" >&2
  exit 1
fi

if ! grep -q 'id("com.android.application")' "${ANDROID_DIR}/settings.gradle.kts"; then
  echo "settings.gradle.kts does not declare the Android application plugin" >&2
  exit 1
fi

if ! grep -q '^distributionUrl=.*gradle-.*\.zip' "${ANDROID_DIR}/gradle/wrapper/gradle-wrapper.properties"; then
  echo "gradle-wrapper.properties has no Gradle distribution" >&2
  exit 1
fi

if git -C "$ROOT_DIR" check-ignore -q apps/demo/android/gradlew; then
  echo "git ignores apps/demo/android/gradlew" >&2
  exit 1
fi

if git -C "$ROOT_DIR" check-ignore -q apps/demo/android/gradle/wrapper/gradle-wrapper.jar; then
  echo "git ignores apps/demo/android/gradle/wrapper/gradle-wrapper.jar" >&2
  exit 1
fi

echo "demo android gradle project ok"
