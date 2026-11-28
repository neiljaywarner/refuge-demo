#!/usr/bin/env bash
# Deploy or update the refuge-demo Docker Compose stack on the VPS.
# Pulls base images and compiles Serverpod binaries on-VPS.
# If Flutter web bundles have not yet been uploaded to sites/{demo,bemademo},
# copies placeholder HTML fallbacks so Caddy serves HTTP 200 immediately.

set -euo pipefail

DEPLOY_DIR="${DEPLOY_DIR:-/opt/refuge-demo}"
COMPOSE_FILE="${COMPOSE_FILE:-${DEPLOY_DIR}/infra/compose.yaml}"
ENV_FILE="${ENV_FILE:-${DEPLOY_DIR}/.env}"

if [[ ! -f "${ENV_FILE}" ]]; then
  echo "Missing ${ENV_FILE}. Run infra/scripts/bootstrap_vps.sh first." >&2
  exit 1
fi

for app in demo bemademo; do
  mkdir -p "${DEPLOY_DIR}/sites/${app}"
  if [[ "${app}" == "demo" && -f "${DEPLOY_DIR}/apps/demo/build/web/index.html" ]]; then
    echo "==> Publishing the neutral web build to sites/demo"
    cp -R "${DEPLOY_DIR}/apps/demo/build/web/." "${DEPLOY_DIR}/sites/demo/"
  elif [[ ! -f "${DEPLOY_DIR}/sites/${app}/index.html" && -f "${DEPLOY_DIR}/infra/sites/${app}/index.html" ]]; then
    cp "${DEPLOY_DIR}/infra/sites/${app}/index.html" "${DEPLOY_DIR}/sites/${app}/index.html"
  fi
done

if [[ ! -f "${COMPOSE_FILE}" ]]; then
  echo "Missing ${COMPOSE_FILE}. Merge PR #2 (compose.yaml) before starting services." >&2
  exit 1
fi

echo "==> Building and starting compose stack..."
docker compose -f "${COMPOSE_FILE}" --env-file "${ENV_FILE}" up -d --build --remove-orphans

echo "==> Waiting for services..."
sleep 4
docker compose -f "${COMPOSE_FILE}" --env-file "${ENV_FILE}" ps
