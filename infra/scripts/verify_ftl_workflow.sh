#!/usr/bin/env bash
# Feature: Manual Test Lab workflow
# Scenario: A dispatch with no Google configuration skips
#   Given the workflow file
#   When FTL_PROJECT_ID and the auth values are absent
#   Then the workflow says it is skipping Firebase Test Lab
#   And it does not fail the job

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
WORKFLOW="${ROOT_DIR}/.github/workflows/ftl.yml"

if [[ ! -f "$WORKFLOW" ]]; then
  echo "missing .github/workflows/ftl.yml" >&2
  exit 1
fi

require() {
  local needle="$1"
  if ! grep -q -- "$needle" "$WORKFLOW"; then
    echo "ftl.yml is missing: $needle" >&2
    exit 1
  fi
}

forbid() {
  local needle="$1"
  if grep -q -- "$needle" "$WORKFLOW"; then
    echo "ftl.yml must not contain: $needle" >&2
    exit 1
  fi
}

require 'workflow_dispatch:'
forbid 'pull_request:'
forbid 'schedule:'
require 'google-github-actions/auth@v3'
require 'google-github-actions/setup-gcloud@v3'
require 'GCP_WORKLOAD_IDENTITY_PROVIDER'
require 'GCP_SERVICE_ACCOUNT'
require 'FIREBASE_SERVICE_ACCOUNT'
require 'FTL_PROJECT_ID'
require 'FTL_RESULTS_BUCKET'
require 'patrol_cli 4.8.0'
require 'just ftl'
require 'Skipping Firebase Test Lab'
require 'actions/upload-artifact@v4'
require "flutter-version: '3.47.7'"
require "java-version: '17'"

if ! grep -q 'ready=false' "$WORKFLOW"; then
  echo "ftl.yml does not record a skipped run" >&2
  exit 1
fi

echo "demo firebase test lab workflow ok"
