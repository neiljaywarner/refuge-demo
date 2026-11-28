set shell := ["bash", "-euo", "pipefail", "-c"]

export PATH := env_var("HOME") + "/.pub-cache/bin:" + env_var("PATH")

default:
    @just --list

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
