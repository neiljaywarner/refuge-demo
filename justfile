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

# Build the neutral web client and copy it onto the demo docroot.
build-demo-web:
    cd apps/demo && flutter build web
    mkdir -p sites/demo
    cp -R apps/demo/build/web/. sites/demo/
