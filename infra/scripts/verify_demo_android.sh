#!/usr/bin/env bash
# Feature: Demo Android Gradle project
# Scenario: The wrapper is present and not gitignored
#   Given the neutral demo app
#   When the Android Gradle project is checked out
#   Then apps/demo/android/gradlew is executable
#   And the wrapper properties name a Gradle distribution
#   And git does not ignore that wrapper
#   And Gradle can configure the project when the app module is absent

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

# Follow symlinks, including relative ones, without readlink -f (macOS).
resolve_executable() {
  local path="$1"
  local dir target
  if [[ "$path" != /* ]]; then
    path="$(pwd -P)/${path}"
  fi
  while [[ -L "$path" ]]; do
    target="$(readlink "$path")"
    if [[ "$target" != /* ]]; then
      dir="$(cd "$(dirname "$path")" && pwd -P)"
      target="${dir}/${target}"
    fi
    dir="$(cd "$(dirname "$target")" && pwd -P)"
    path="${dir}/$(basename "$target")"
  done
  printf '%s\n' "$path"
}

# SDK root for a flutter executable. Direct paths and symlinks both work.
flutter_sdk_from_executable() {
  local resolved
  resolved="$(resolve_executable "$1")"
  (cd "$(dirname "$resolved")/.." && pwd -P)
}

selftest_flutter_sdk_from_executable() {
  local tmp sdk link resolved
  tmp="$(mktemp -d)"
  sdk="${tmp}/opt/flutter"
  mkdir -p "${sdk}/bin" "${tmp}/usr/local/bin"
  printf '#!/bin/sh\n' >"${sdk}/bin/flutter"
  chmod +x "${sdk}/bin/flutter"
  ln -s "${sdk}/bin/flutter" "${tmp}/usr/local/bin/flutter"
  ln -s "../../../opt/flutter/bin/flutter" "${tmp}/usr/local/bin/flutter-rel"
  resolved="$(flutter_sdk_from_executable "${tmp}/usr/local/bin/flutter")"
  if [[ "$resolved" != "$sdk" ]]; then
    echo "symlink flutter resolved to ${resolved}, expected the SDK root" >&2
    rm -rf "$tmp"
    exit 1
  fi
  resolved="$(flutter_sdk_from_executable "${tmp}/usr/local/bin/flutter-rel")"
  if [[ "$resolved" != "$sdk" ]]; then
    echo "relative symlink flutter resolved to ${resolved}, expected the SDK root" >&2
    rm -rf "$tmp"
    exit 1
  fi
  resolved="$(flutter_sdk_from_executable "${sdk}/bin/flutter")"
  if [[ "$resolved" != "$sdk" ]]; then
    echo "direct flutter resolved to ${resolved}, expected the SDK root" >&2
    rm -rf "$tmp"
    exit 1
  fi
  rm -rf "$tmp"
  echo "flutter sdk path resolution ok"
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

if git -C "$ROOT_DIR" check-ignore --no-index -q apps/demo/android/gradlew; then
  echo "git ignores apps/demo/android/gradlew" >&2
  exit 1
fi

if git -C "$ROOT_DIR" check-ignore --no-index -q apps/demo/android/gradle/wrapper/gradle-wrapper.jar; then
  echo "git ignores apps/demo/android/gradle/wrapper/gradle-wrapper.jar" >&2
  exit 1
fi

selftest_flutter_sdk_from_executable

flutter_sdk=""
if [[ -n "${FLUTTER_ROOT:-}" && -d "${FLUTTER_ROOT}/packages/flutter_tools/gradle" ]]; then
  flutter_sdk="$FLUTTER_ROOT"
elif command -v flutter >/dev/null 2>&1; then
  flutter_bin="$(command -v flutter)"
  flutter_sdk="$(flutter_sdk_from_executable "$flutter_bin")"
fi
if [[ -z "$flutter_sdk" || ! -d "$flutter_sdk/packages/flutter_tools/gradle" ]]; then
  echo "flutter SDK not found; cannot run gradlew help" >&2
  exit 1
fi

local_props="${ANDROID_DIR}/local.properties"
remove_local_props=0
if [[ ! -f "$local_props" ]]; then
  printf 'flutter.sdk=%s\n' "$flutter_sdk" >"$local_props"
  remove_local_props=1
fi
cleanup_local_props() {
  if [[ "$remove_local_props" -eq 1 ]]; then
    rm -f "$local_props"
  fi
}
trap cleanup_local_props EXIT

echo "running gradlew help"
(cd "$ANDROID_DIR" && ./gradlew help --no-daemon)

echo "demo android gradle project ok"
