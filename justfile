set shell := ["bash", "-euo", "pipefail", "-c"]

export PATH := env_var("HOME") + "/.pub-cache/bin:" + env_var("PATH")

default:
    @just --list

# Paths match CI packages-and-ratchet plus the server tree `just check` already formats.
# Verify formatting. Does not rewrite files.
format:
    dart format --output=none --set-exit-if-changed packages/refuge_core packages/refuge_course_video packages/refuge_courses packages/refuge_video_call packages/refuge_ui server/refuge_demo_server tool apps/demo apps/golfclub apps/runclub test

# Static analysis. Infos fail the command.
# `apps/demo` stays on the CI job (Flutter 3.47.7). A newer local SDK reports
# deprecated_member_use infos for package:flutter/material.dart and fails --fatal-infos.
analyze:
    dart analyze --fatal-infos packages/refuge_core packages/refuge_course_video packages/refuge_courses packages/refuge_video_call packages/refuge_ui tool test
    cd server/refuge_demo_server && dart analyze --fatal-infos

# Tests the packages CI job already runs for the workspace and the demo app.
test:
    dart test packages/refuge_core
    dart test test/firebase_test_lab_support_test.dart
    dart test test/pending_journeys_test.dart
    flutter test apps/demo/test
    flutter test packages/refuge_course_video/test
    flutter test packages/refuge_courses/test
    flutter test packages/refuge_video_call/test
    flutter test apps/golfclub/test
    flutter test apps/runclub/test

# Parse every Maestro YAML flow. Does not launch a device or browser.
maestro-parse:
    bash infra/scripts/verify_maestro_flows.sh

# What to read first. Prints the live hub head so the rest of the tree can wait.
status:
    #!/usr/bin/env bash
    set -euo pipefail
    echo "Gates: just format && just analyze && just test"
    if [[ -f 3dec_status.md ]]; then
      echo "--- 3dec_status.md (first 70 lines) ---"
      sed -n '1,70p' 3dec_status.md
    else
      echo "--- status.md (first 40 lines) ---"
      sed -n '1,40p' status.md
    fi

# Format, analyze, and run workspace tests + coverage ratchet
check:
    dart format --output=none --set-exit-if-changed packages server/refuge_demo_server tool
    dart analyze --fatal-infos packages tool
    cd server/refuge_demo_server && dart analyze --fatal-infos
    dart test packages/refuge_core

# Enforce non-decreasing test coverage against .coverage_baseline
ratchet lcov_path="packages/refuge_core/coverage/lcov.info":
    dart run tool/check_coverage_ratchet.dart --lcov {{lcov_path}} --baseline .coverage_baseline

# Seed both demo databases (requires docker compose stack running on VPS/local)
seed target="all":
    bash infra/scripts/seed_demo.sh {{target}}

# Reset one or both demo databases cleanly back to initial seed
reset target="demo":
    bash infra/scripts/reset_demo.sh {{target}}

# Check the Patrol CLI against the demo Android project.
patrol-doctor:
    cd apps/demo && patrol doctor

# Run the demo home smoke on a connected Android device or emulator.
patrol-android:
    cd apps/demo && patrol test --target integration_test/home_smoke_test.dart

# Print the Firebase Test Lab command. Does not call gcloud.
ftl-dry:
    dart run tool/run_firebase_test_lab.dart --dry-run

# Build the Patrol APK pair and check the demo package id.
ftl-build:
    dart run tool/run_firebase_test_lab.dart --build-only

# Build, check the package id, and run one device on Firebase Test Lab.
ftl:
    dart run tool/run_firebase_test_lab.dart

# Build the neutral web client and copy it onto the demo docroot.
build-demo-web:
    cd apps/demo && flutter build web
    bash infra/scripts/verify_demo_web_fonts.sh
    mkdir -p sites/demo
    cp -R apps/demo/build/web/. sites/demo/
