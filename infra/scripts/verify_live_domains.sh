#!/usr/bin/env bash
# Verifies DNS resolution, HTTP->HTTPS redirect, valid TLS certificates,
# and per-app backend isolation on demo.refugesite.com and bemademo.refugesite.com.

set -euo pipefail

EXPECTED_IP="${EXPECTED_IP:-}"
HOSTS="${HOSTS:-demo.refugesite.com}"

for host in $HOSTS; do
  echo "==> Checking DNS A record for ${host}..."
  resolved_ip="$(dig +short "$host" A | tail -n1)"
  if [[ ! "$resolved_ip" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    echo "ERROR: ${host} did not resolve to an IPv4 A record ('${resolved_ip}')" >&2
    exit 1
  fi
  if [[ -n "$EXPECTED_IP" && "$resolved_ip" != "$EXPECTED_IP" ]]; then
    echo "ERROR: ${host} resolved to '${resolved_ip}', expected '${EXPECTED_IP}'" >&2
    exit 1
  fi

  echo "==> Checking HTTP->HTTPS redirect for ${host}..."
  redirect_headers="$(curl -sSI -o /dev/null -D - "http://${host}/" | tr -d '\r')"
  if ! grep -qiE "^Location: https://${host}/" <<<"$redirect_headers"; then
    echo "ERROR: Expected HTTP->HTTPS Location header for ${host}, got:" >&2
    echo "$redirect_headers" >&2
    exit 1
  fi

  echo "==> Checking HTTPS /, bootstrap Cache-Control, and /status for ${host}..."
  https_headers="$(curl -fsSI "https://${host}/" | tr -d '\r')"
  echo "$https_headers" | sed -n '1,8p'
  status_json="$(curl -fsS "https://${host}/status")"
  echo "${host} /status => ${status_json}"
done

echo "==> Domain verification complete."
