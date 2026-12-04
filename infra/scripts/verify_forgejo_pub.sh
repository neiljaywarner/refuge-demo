#!/usr/bin/env bash
set -euo pipefail

PROJECT="refuge_forgejo_$$"
cleanup() { docker rm -f "${PROJECT}" >/dev/null 2>&1 || true; }
trap cleanup EXIT

docker run -d --name "${PROJECT}" -p 127.0.0.1::3000 \
  -e FORGEJO__database__DB_TYPE=sqlite3 \
  -e FORGEJO__security__INSTALL_LOCK=true \
  -e FORGEJO__service__DISABLE_REGISTRATION=true \
  -e FORGEJO__service__REQUIRE_SIGNIN_VIEW=true \
  -e FORGEJO__packages__ENABLED=true \
  codeberg.org/forgejo/forgejo:15 >/dev/null

PORT="$(docker port "${PROJECT}" 3000/tcp | head -n1 | awk -F: '{print $NF}')"
for _ in $(seq 1 30); do
  if curl -fsS "http://127.0.0.1:${PORT}/api/healthz" >/dev/null 2>&1; then break; fi
  sleep 2
done

docker exec -u git "${PROJECT}" forgejo admin user create --username refuge --password "RefugeTempPass123!" --email refuge@example.com --admin >/dev/null
TOKEN="$(docker exec -u git "${PROJECT}" forgejo admin user generate-access-token --username refuge --token-name ci-pub --scopes write:package,read:package --raw)"
FORGEJO_PUB_URL="http://127.0.0.1:${PORT}/api/packages/refuge/pub" FORGEJO_PUB_TOKEN="${TOKEN}" dart run tool/forgejo_pub_cli.dart verify
