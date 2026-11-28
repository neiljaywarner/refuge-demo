#!/usr/bin/env bash
# Install (or update) the nightly backup timer on the VPS. Run as root.
# Creates /etc/refuge-demo/backup.env from the example if it does not exist yet
# (root-only, 0600) but never overwrites an existing one. Does not start the
# timer until real credentials are present.
set -euo pipefail

DEPLOY_DIR="${DEPLOY_DIR:-/opt/refuge-demo}"
ENV_DIR=/etc/refuge-demo
ENV_FILE="${ENV_DIR}/backup.env"

[[ $EUID -eq 0 ]] || { echo "Run as root." >&2; exit 1; }
install -d -m 0755 -o root -g root "${ENV_DIR}"
if [[ ! -f "${ENV_FILE}" ]]; then
  install -m 0600 -o root -g root "${DEPLOY_DIR}/infra/backup.env.example" "${ENV_FILE}"
  echo "Created ${ENV_FILE} with placeholders. Edit it, then re-run this script."
fi
chmod 0600 "${ENV_FILE}"
chown deploy:docker "${DEPLOY_DIR}/backups" 2>/dev/null || true

install -m 0644 "${DEPLOY_DIR}/infra/systemd/refuge-backup.service" /etc/systemd/system/
install -m 0644 "${DEPLOY_DIR}/infra/systemd/refuge-backup.timer" /etc/systemd/system/
systemctl daemon-reload

if grep -E -q '^R2_[A-Z_]+=.*REPLACE_' "${ENV_FILE}"; then
  echo "Timer installed but NOT enabled: ${ENV_FILE} still has placeholder R2_* values."
  exit 0
fi
systemctl enable --now refuge-backup.timer
systemctl list-timers refuge-backup.timer --no-pager
