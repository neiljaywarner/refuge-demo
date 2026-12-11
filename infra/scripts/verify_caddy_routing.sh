#!/usr/bin/env bash
# Verifies Caddyfile host routing, no-cache bootstrap headers, and .wasm pre-SPA
# static handling inside an isolated ephemeral caddy:2-alpine container.

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SOURCE_CADDYFILE="${ROOT_DIR}/infra/Caddyfile"
CONTAINER_NAME="refuge_caddy_verify_$$"
TMP_DIR="$(mktemp -d)"

cleanup() {
  local exit_code=$?
  if [[ $exit_code -ne 0 ]]; then
    echo "=== Caddy Verification Logs on Failure ===" >&2
    docker logs --tail=50 "$CONTAINER_NAME" >&2 || true
  fi
  docker rm -f "$CONTAINER_NAME" >/dev/null 2>&1 || true
  rm -rf "$TMP_DIR"
}
trap cleanup EXIT

cp -R "${ROOT_DIR}/infra/sites/demo" "${TMP_DIR}/demo"
cp -R "${ROOT_DIR}/infra/sites/bemademo" "${TMP_DIR}/bemademo"
# Synthetic WASM magic bytes to prove @static serves .wasm rather than index.html fallback.
printf '\000asm\001\000\000\000' > "${TMP_DIR}/demo/sqlite3.wasm"
chmod -R a+rX "$TMP_DIR"

{
  cat <<'EOF'
{
	auto_https off
	http_port 8080
}
EOF
  sed -E 's|^([a-z0-9.-]+\.refugesite\.com)[[:space:]]*\{|http://\1 {|' "$SOURCE_CADDYFILE"
} > "${TMP_DIR}/Caddyfile"

echo "==> Starting ephemeral Caddy router verification container (${CONTAINER_NAME})..."
docker run -d --name "$CONTAINER_NAME" -p 127.0.0.1::8080 \
  -v "${TMP_DIR}/Caddyfile:/etc/caddy/Caddyfile:ro" \
  -v "${TMP_DIR}/demo:/srv/sites/demo:ro" \
  -v "${TMP_DIR}/bemademo:/srv/sites/bemademo:ro" \
  caddy:2-alpine >/dev/null

PORT_LINE="$(docker port "$CONTAINER_NAME" 8080/tcp | head -n1)"
BASE_URL="http://${PORT_LINE}"

for _ in $(seq 1 20); do
  if curl -sS -o /dev/null -H "Host: demo.refugesite.com" "${BASE_URL}/"; then
    break
  fi
  sleep 0.5
done

echo "==> Checking demo.refugesite.com HTML, Cache-Control, and WASM routing..."
demo_headers="$(curl -fsSI -H "Host: demo.refugesite.com" "${BASE_URL}/" | tr -d '\r')"
grep -qi '^Cache-Control:.*no-cache' <<<"$demo_headers"
demo_body="$(curl -fsS -H "Host: demo.refugesite.com" "${BASE_URL}/")"
grep -q 'Refuge Demo (Neutral Walking Skeleton)' <<<"$demo_body"

# Verify SPA fallback works for deep routes while .wasm returns raw binary (not HTML)
deep_body="$(curl -fsS -H "Host: demo.refugesite.com" "${BASE_URL}/post/demo-123")"
grep -q 'Refuge Demo (Neutral Walking Skeleton)' <<<"$deep_body"

wasm_code="$(curl -sS -o "${TMP_DIR}/fetched.wasm" -w '%{http_code}' -H "Host: demo.refugesite.com" "${BASE_URL}/sqlite3.wasm")"
[[ "$wasm_code" == "200" ]]
if grep -q '<!doctype html>' "${TMP_DIR}/fetched.wasm" 2>/dev/null; then
  echo "ERROR: Caddy returned HTML fallback for /sqlite3.wasm!" >&2
  exit 1
fi

echo "==> Checking bemademo.refugesite.com vhost routing..."
bema_body="$(curl -fsS -H "Host: bemademo.refugesite.com" "${BASE_URL}/")"
grep -q 'BEMA-Styled Refuge Demo' <<<"$bema_body"

echo "==> Checking /api/v1/clubs/* CORS & preflight isolation on demo.refugesite.com..."
golf_origin="https://refuge-golfclub-demo.web.app"
run_origin="https://refuge-runclub-demo.web.app"

golf_preflight_headers="$(curl -sSD - -o /dev/null -X OPTIONS \
  -H "Host: demo.refugesite.com" \
  -H "Origin: ${golf_origin}" \
  -H "Access-Control-Request-Method: POST" \
  "${BASE_URL}/api/v1/clubs/cedar-hollow/slots" | tr -d '\r')"
grep -q '^HTTP/.* 204' <<<"$golf_preflight_headers"
grep -qi "^Access-Control-Allow-Origin: ${golf_origin}$" <<<"$golf_preflight_headers"
grep -qi '^Access-Control-Allow-Headers:.*X-Club-Guest' <<<"$golf_preflight_headers"
grep -qi '^Vary:.*Origin' <<<"$golf_preflight_headers"

run_preflight_headers="$(curl -sSD - -o /dev/null -X OPTIONS \
  -H "Host: demo.refugesite.com" \
  -H "Origin: ${run_origin}" \
  -H "Access-Control-Request-Method: GET" \
  "${BASE_URL}/api/v1/clubs/lakeside-saturday/slots" | tr -d '\r')"
grep -q '^HTTP/.* 204' <<<"$run_preflight_headers"
grep -qi "^Access-Control-Allow-Origin: ${run_origin}$" <<<"$run_preflight_headers"

evil_headers="$(curl -sSD - -o /dev/null -X OPTIONS \
  -H "Host: demo.refugesite.com" \
  -H "Origin: https://evil.example" \
  "${BASE_URL}/api/v1/clubs/cedar-hollow/slots" | tr -d '\r')"
if grep -qi '^Access-Control-Allow-Origin:' <<<"$evil_headers"; then
  echo "ERROR: Untrusted origin received Access-Control-Allow-Origin!" >&2
  exit 1
fi

root_cors_headers="$(curl -sSD - -o /dev/null \
  -H "Host: demo.refugesite.com" \
  -H "Origin: ${golf_origin}" \
  "${BASE_URL}/" | tr -d '\r')"
if grep -qi '^Access-Control-Allow-Origin:' <<<"$root_cors_headers"; then
  echo "ERROR: Root route leaked Access-Control-Allow-Origin!" >&2
  exit 1
fi

snapshot_cors_headers="$(curl -sSD - -o /dev/null -X OPTIONS \
  -H "Host: demo.refugesite.com" \
  -H "Origin: ${golf_origin}" \
  "${BASE_URL}/api/v1/snapshot" | tr -d '\r')"
if grep -qi '^Access-Control-Allow-Origin:' <<<"$snapshot_cors_headers"; then
  echo "ERROR: /api/v1/snapshot leaked Access-Control-Allow-Origin!" >&2
  exit 1
fi

bema_cors_headers="$(curl -sSD - -o /dev/null -X OPTIONS \
  -H "Host: bemademo.refugesite.com" \
  -H "Origin: ${golf_origin}" \
  "${BASE_URL}/api/v1/clubs/cedar-hollow/slots" | tr -d '\r')"
if grep -qi '^Access-Control-Allow-Origin:' <<<"$bema_cors_headers"; then
  echo "ERROR: bemademo leaked club Access-Control-Allow-Origin!" >&2
  exit 1
fi

echo "==> Caddy vhost, Cache-Control, SPA fallback, WASM, and club CORS routing verified."
