# Refuge Demo VPS Operations Guide

## Layout on VPS (`/opt/refuge-demo`)

- `/opt/refuge-demo/` — Git checkout of `neiljaywarner/refuge-demo`
- `/opt/refuge-demo/.env` — On-box secrets (`chmod 600`, **never committed**)
- `/opt/refuge-demo/sites/demo/` — Static Flutter web build for `https://demo.refugesite.com`
- `/opt/refuge-demo/sites/bemademo/` — Static Flutter web build for `https://bemademo.refugesite.com`
- `/opt/refuge-demo/backups/` — Local 7-day rolling `pg_dump -Fc` archives (plus optional off-box sync)
- `/opt/refuge-demo/infra/Caddyfile` — Automatic Let's Encrypt HTTPS + per-host reverse proxy

## Network & Port Model

- Only ports **`22` (SSH)**, **`80` (HTTP -> HTTPS)**, and **`443` (HTTPS)** are open via UFW.
- Postgres 16 listens only on the internal Docker bridge (`db_net`) with zero host port bindings.
- `refuge-demo-server` and `bema-demo-server` listen only on the internal `web_net` bridge on port `8082` (`Caddy` terminates TLS and proxies `/status` and `/api/*`).

## First-Time VPS Bootstrap

```bash
sudo bash /opt/refuge-demo/infra/scripts/bootstrap_vps.sh
```

Harden SSH **only after** verifying a second un-multiplexed key login session:

```bash
ssh -o ControlMaster=no -o BatchMode=yes refuge-vps 'echo KEY_AUTH_OK'
sudo HARDEN_SSH=true bash /opt/refuge-demo/infra/scripts/bootstrap_vps.sh
ssh -o ControlMaster=no -o BatchMode=yes refuge-vps 'echo STILL_OK'
```

## Deploy, Restart & Logs

```bash
# Deploy or update containers.
# If apps/demo/build/web exists, the script publishes it to sites/demo.
# Otherwise the placeholder HTML stays in place.
bash /opt/refuge-demo/infra/scripts/deploy_stack.sh

# Or build on a machine with Flutter, then let the script publish:
#   just build-demo-web
#   bash infra/scripts/deploy_stack.sh

# Check status
docker compose -f /opt/refuge-demo/infra/compose.yaml --env-file /opt/refuge-demo/.env ps

# Tail logs for one service without interrupting the other
docker compose -f /opt/refuge-demo/infra/compose.yaml --env-file /opt/refuge-demo/.env logs -f refuge-demo-server

# Restart one backend independently
docker compose -f /opt/refuge-demo/infra/compose.yaml --env-file /opt/refuge-demo/.env restart bema-demo-server
```

## Per-App Container & Database Isolation

- `refuge-demo-server` runs cleanly as an independent container bound solely to database `refuge_demo` using non-superuser, `NOBYPASSRLS` role `refuge_demo_user`.
- `bema-demo-server` runs independently bound solely to database `bema_demo` using non-superuser, `NOBYPASSRLS` role `bema_demo_user`.
- `caddy` has no blocking `depends_on` backend health requirement so one crashing demo container never prevents the other subdomain from serving traffic.
- Verify engine-boundary cross-DB denial and fault isolation in CI or a disposable local Docker Compose project via:

```bash
bash infra/scripts/verify_isolation.sh
```
