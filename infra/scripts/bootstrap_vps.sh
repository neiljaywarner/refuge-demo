#!/usr/bin/env bash
# Idempotent Ubuntu 24.04 VPS bootstrap for /opt/refuge-demo.
# Installs Docker Engine + Compose plugin, configures UFW (22/80/443),
# fail2ban, unattended-upgrades, non-root deploy user (preserving existing
# authorized keys), and generates /opt/refuge-demo/.env (chmod 600) on-box.

set -euo pipefail

DEPLOY_DIR="${DEPLOY_DIR:-/opt/refuge-demo}"
DEPLOY_USER="${DEPLOY_USER:-deploy}"
ENV_FILE="${DEPLOY_DIR}/.env"
HARDEN_SSH="${HARDEN_SSH:-false}"

if [[ "$(id -u)" -ne 0 ]]; then
  echo "Run bootstrap_vps.sh as root (or via sudo)." >&2
  exit 1
fi

export DEBIAN_FRONTEND=noninteractive

echo "==> Installing base packages, ufw, fail2ban, unattended-upgrades..."
apt-get update -qq
apt-get install -y -qq ca-certificates curl gnupg openssl postgresql-client ufw fail2ban unattended-upgrades

if ! command -v docker >/dev/null 2>&1 || ! docker compose version >/dev/null 2>&1; then
  echo "==> Installing Docker Engine & Compose plugin from official repo..."
  install -m 0755 -d /etc/apt/keyrings
  curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
  chmod a+r /etc/apt/keyrings/docker.asc

  # shellcheck source=/dev/null
  . /etc/os-release
  echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu ${VERSION_CODENAME} stable" \
    > /etc/apt/sources.list.d/docker.list

  apt-get update -qq
  apt-get install -y -qq docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
  systemctl enable --now docker
fi

echo "==> Configuring UFW firewall (22, 80, 443 only)..."
ufw default deny incoming
ufw default allow outgoing
ufw allow 22/tcp
ufw allow 80/tcp
ufw allow 443/tcp
ufw --force enable

echo "==> Enabling fail2ban & unattended-upgrades..."
systemctl enable --now fail2ban
dpkg-reconfigure -f noninteractive unattended-upgrades || true

if ! id -u "${DEPLOY_USER}" >/dev/null 2>&1; then
  echo "==> Creating non-root ${DEPLOY_USER} user with existing SSH keys..."
  useradd -m -s /bin/bash -G docker "${DEPLOY_USER}"
fi
usermod -aG docker "${DEPLOY_USER}"

if [[ -f /root/.ssh/authorized_keys ]]; then
  install -d -m 0700 -o "${DEPLOY_USER}" -g "${DEPLOY_USER}" "/home/${DEPLOY_USER}/.ssh"
  install -m 0600 -o "${DEPLOY_USER}" -g "${DEPLOY_USER}" /root/.ssh/authorized_keys "/home/${DEPLOY_USER}/.ssh/authorized_keys"
fi

echo "==> Preparing ${DEPLOY_DIR} directories..."
mkdir -p "${DEPLOY_DIR}/sites/demo" "${DEPLOY_DIR}/sites/bemademo" "${DEPLOY_DIR}/backups"
chown -R "${DEPLOY_USER}:docker" "${DEPLOY_DIR}"

if [[ ! -f "${ENV_FILE}" ]]; then
  echo "==> Generating on-box secrets in ${ENV_FILE} (chmod 600)..."
  umask 077
  cat > "${ENV_FILE}" <<EOF
POSTGRES_SUPERUSER_PASSWORD=$(openssl rand -hex 24)
REFUGE_DEMO_DB_PASSWORD=$(openssl rand -hex 24)
BEMA_DEMO_DB_PASSWORD=$(openssl rand -hex 24)
REFUGE_DEMO_SESSION_SECRET=$(openssl rand -hex 32)
BEMA_DEMO_SESSION_SECRET=$(openssl rand -hex 32)
REFUGE_DEMO_SERVICE_SECRET=$(openssl rand -hex 24)
BEMA_DEMO_SERVICE_SECRET=$(openssl rand -hex 24)
DEMO_UNLOCK_CODE=$(openssl rand -hex 4)
DEMO_ADMIN_RESET_TOKEN=$(openssl rand -hex 24)
DEMO_STREAM_API_KEY=
DEMO_STREAM_API_SECRET=
OFFBOX_BUCKET_URI=
AWS_ACCESS_KEY_ID=
AWS_SECRET_ACCESS_KEY=
AWS_ENDPOINT_URL=
EOF
  chmod 600 "${ENV_FILE}"
  chown "${DEPLOY_USER}:docker" "${ENV_FILE}"
fi

if [[ "${HARDEN_SSH}" == "true" ]]; then
  echo "==> Applying SSH passwordless hardening drop-in..."
  cat > /etc/ssh/sshd_config.d/99-refuge-hardening.conf <<'EOF'
PasswordAuthentication no
KbdInteractiveAuthentication no
PermitRootLogin prohibit-password
PubkeyAuthentication yes
EOF
  sshd -t
  systemctl reload ssh || systemctl reload sshd
fi

echo "==> Bootstrap complete."
docker --version
docker compose version
ufw status
