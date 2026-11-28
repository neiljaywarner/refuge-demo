#!/usr/bin/env bash
# Feature: Demo Android Gradle project
# Scenario: The wrapper is present and not gitignored
#   Given the neutral demo app
#   When the Android Gradle project is checked out
#   Then apps/demo/android/gradlew is executable
#   And the wrapper properties name a Gradle distribution
#   And git does not ignore that wrapper
#   And Gradle can configure the project
# Scenario: The package id is the neutral demo
#   Given the Android Gradle project
#   When the app module is checked
#   Then applicationId is com.refugesite.demo
#   And the launcher activity is MainActivity
#   And the app label is Northstar Maker Collective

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

# sdk.dir from an existing local.properties file. Empty when the key is absent.
android_sdk_dir_from_properties() {
  local file="$1"
  local line value
  [[ -f "$file" ]] || return 0
  while IFS= read -r line || [[ -n "$line" ]]; do
    line="${line%$'\r'}"
    case "$line" in
      sdk.dir=*)
        value="${line#sdk.dir=}"
        value="${value//\\:/:}"
        value="${value//\\\\/\\}"
        printf '%s\n' "$value"
        return 0
        ;;
    esac
  done <"$file"
}

# Env first, then an existing sdk.dir, then a known CI install path.
resolve_android_sdk() {
  local env_home="$1"
  local env_root="$2"
  local props="$3"
  local fallback="$4"
  local found=""
  if [[ -n "$env_home" ]]; then
    found="$env_home"
  elif [[ -n "$env_root" ]]; then
    found="$env_root"
  else
    found="$(android_sdk_dir_from_properties "$props")"
  fi
  if [[ -z "$found" && -d "$fallback" ]]; then
    found="$fallback"
  fi
  printf '%s\n' "$found"
}

selftest_android_sdk_dir_from_properties() {
  local tmp file got
  tmp="$(mktemp -d)"
  file="${tmp}/local.properties"
  printf 'flutter.sdk=/opt/flutter\nsdk.dir=/opt/android-sdk\n' >"$file"
  got="$(resolve_android_sdk "" "" "$file" "${tmp}/missing")"
  if [[ "$got" != "/opt/android-sdk" ]]; then
    echo "sdk.dir was ignored; resolved to ${got:-<empty>}" >&2
    rm -rf "$tmp"
    exit 1
  fi
  printf 'sdk.dir=C\\:/Android/Sdk\n' >"$file"
  got="$(android_sdk_dir_from_properties "$file")"
  if [[ "$got" != "C:/Android/Sdk" ]]; then
    echo "escaped sdk.dir parsed as ${got:-<empty>}" >&2
    rm -rf "$tmp"
    exit 1
  fi
  got="$(resolve_android_sdk "/from/env" "" "$file" "${tmp}/missing")"
  if [[ "$got" != "/from/env" ]]; then
    echo "ANDROID_HOME lost to sdk.dir; resolved to ${got:-<empty>}" >&2
    rm -rf "$tmp"
    exit 1
  fi
  rm -rf "$tmp"
  echo "android sdk.dir lookup ok"
}

selftest_flutter_sdk_from_executable() {
  local tmp sdk resolved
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

APP_DIR="${ANDROID_DIR}/app"
require_file "${APP_DIR}/build.gradle.kts"
require_file "${APP_DIR}/src/main/AndroidManifest.xml"
require_file "${APP_DIR}/src/main/kotlin/com/refugesite/demo/MainActivity.kt"
require_file "${APP_DIR}/src/main/res/values/styles.xml"
require_file "${APP_DIR}/src/debug/AndroidManifest.xml"
require_file "${APP_DIR}/src/profile/AndroidManifest.xml"

if ! grep -q 'namespace = "com.refugesite.demo"' "${APP_DIR}/build.gradle.kts"; then
  echo "namespace is not com.refugesite.demo" >&2
  exit 1
fi

if ! grep -q 'applicationId = "com.refugesite.demo"' "${APP_DIR}/build.gradle.kts"; then
  echo "applicationId is not com.refugesite.demo" >&2
  exit 1
fi

if ! grep -q 'package com.refugesite.demo' "${APP_DIR}/src/main/kotlin/com/refugesite/demo/MainActivity.kt"; then
  echo "MainActivity is not in package com.refugesite.demo" >&2
  exit 1
fi

if ! grep -q 'android:name=".MainActivity"' "${APP_DIR}/src/main/AndroidManifest.xml"; then
  echo "launcher activity is not MainActivity" >&2
  exit 1
fi

if ! grep -q 'android:label="Northstar Maker Collective"' "${APP_DIR}/src/main/AndroidManifest.xml"; then
  echo "app label is not Northstar Maker Collective" >&2
  exit 1
fi

selftest_flutter_sdk_from_executable
selftest_android_sdk_dir_from_properties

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

android_sdk="$(resolve_android_sdk \
  "${ANDROID_HOME:-}" \
  "${ANDROID_SDK_ROOT:-}" \
  "${ANDROID_DIR}/local.properties" \
  "/usr/local/lib/android/sdk")"
if [[ -n "$android_sdk" ]]; then
  export ANDROID_HOME="$android_sdk"
  export ANDROID_SDK_ROOT="$android_sdk"
elif [[ -d "${APP_DIR}" ]]; then
  echo "Android SDK not found; cannot run gradlew help with the app module" >&2
  exit 1
fi

local_props="${ANDROID_DIR}/local.properties"
remove_local_props=0
if [[ ! -f "$local_props" ]]; then
  {
    printf 'flutter.sdk=%s\n' "$flutter_sdk"
    if [[ -n "$android_sdk" ]]; then
      printf 'sdk.dir=%s\n' "$android_sdk"
    fi
  } >"$local_props"
  remove_local_props=1
fi
cleanup_local_props() {
  if [[ "$remove_local_props" -eq 1 ]]; then
    rm -f "$local_props"
  fi
}
trap cleanup_local_props EXIT

# Maven Central sometimes answers 429 while CI resolves the Kotlin plugin.
# Retry only that response so a real Gradle failure still fails the job.
run_gradle_help() {
  local attempt log status
  attempt=1
  while [[ "$attempt" -le 4 ]]; do
    log=$(mktemp)
    status=0
    if [[ "$attempt" -eq 1 ]]; then
      (cd "$ANDROID_DIR" && ./gradlew help --no-daemon) >"$log" 2>&1 || status=$?
    else
      (cd "$ANDROID_DIR" && ./gradlew help --no-daemon --refresh-dependencies) >"$log" 2>&1 || status=$?
    fi
    cat "$log"
    if [[ "$status" -eq 0 ]]; then
      rm -f "$log"
      return 0
    fi
    if [[ "$attempt" -lt 4 ]] && grep -q '429' "$log"; then
      echo "Gradle dependency fetch returned 429; retry ${attempt} of 3" >&2
      rm -f "$log"
      sleep $((attempt * 20))
      attempt=$((attempt + 1))
      continue
    fi
    rm -f "$log"
    return "$status"
  done
  return 1
}

echo "running gradlew help"
run_gradle_help

echo "demo android gradle project ok"
