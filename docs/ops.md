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

## Invite-only club sandbox (opt-in)

Production stays strict by default. Only the configured bootstrap organizer email can claim the first organizer seat of an empty club.

To let visitors try the Organizer flow with their own verified email on a public demo host:

```bash
# In the on-box env file (chmod 600). Never commit populated values.
# REFUGE_DEMO_CLUB_SELF_SERVE_BOOTSTRAP=true
# REFUGE_DEMO_CLUB_RESET_NOTICE=Demo resets daily at 3:00 AM CT.
```

The server enables self-serve bootstrap only when `CLUB_DEMO_SELF_SERVE_BOOTSTRAP` is exactly `true`. The sign-in screen then shows a plain-English welcome card, "Welcome to the try-it-out club", which explains that the club is a safe practice space, that the first verified sign-in on an empty club becomes Organizer, and that it clears every night at 3:00 AM CT. After the club has one member, later visitors still need an invite. `REFUGE_DEMO_CLUB_RESET_NOTICE` is returned by the sandbox metadata endpoint; the welcome card itself states the 3:00 AM CT reset in plain English.

Reset club tables daily. The script refuses to run unless `CLUB_DEMO_RESET_CONFIRM=reset-club-demo` and `CLUB_DEMO_RESET_DB` (or `PGDATABASE`) are set. It looks up the `postgres` service in this Compose project only, and it refuses to run unless that lookup finds exactly one container. Set `PG_CONTAINER` when the lookup is empty or ambiguous.

```bash
CLUB_DEMO_RESET_CONFIRM=reset-club-demo \
CLUB_DEMO_RESET_DB=refuge_demo \
bash /opt/refuge-demo/infra/scripts/reset_club_demo.sh
```

The reset runs in one Postgres transaction, disables the append-only `club_audit_no_change` trigger, truncates club tables, and re-enables the trigger before commit.

The reset empties eight club tables: `club_reports`, `club_content`, `club_mutes`, `club_dm_optin`, `club_settings`, `club_invites`, `club_members`, and `club_audit`. Because the trigger change happens inside the same transaction, `club_audit_no_change` is enabled again whether the reset commits or rolls back. Running the reset twice is safe: empty tables stay empty.

### Nightly timer

On a public demo host, a systemd timer runs the reset every night at 3:00 AM Central (`America/Chicago`), so daylight saving time is handled automatically. The timer's service sets `CLUB_DEMO_RESET_CONFIRM=reset-club-demo` and pins both the target database (`CLUB_DEMO_RESET_DB`) and the Postgres container (`PG_CONTAINER`) explicitly, so the script never has to guess which database to clear. Keep those values in the service unit or an on-box env file, never in the repository.

Check the timer without changing anything:

```bash
systemctl list-timers --all
journalctl -u <reset-service-unit> --since yesterday
```

Safeguards, in short:

- The script refuses to run unless `CLUB_DEMO_RESET_CONFIRM=reset-club-demo`.
- The script refuses to run unless the target database is named explicitly.
- Container discovery only looks inside this Compose project and refuses zero or several matches.
- The audit trigger is disabled and re-enabled inside one transaction.
- `bash infra/scripts/verify_club_demo_reset.sh` checks the refusal guards in CI without touching a database.
- Never point the reset at a database that holds real member data.

## Per-App Container & Database Isolation

- `refuge-demo-server` runs cleanly as an independent container bound solely to database `refuge_demo` using non-superuser, `NOBYPASSRLS` role `refuge_demo_user`.
- `bema-demo-server` runs independently bound solely to database `bema_demo` using non-superuser, `NOBYPASSRLS` role `bema_demo_user`.
- `caddy` has no blocking `depends_on` backend health requirement so one crashing demo container never prevents the other subdomain from serving traffic.
- Verify engine-boundary cross-DB denial and fault isolation in CI or a disposable local Docker Compose project via:

```bash
bash infra/scripts/verify_isolation.sh
```
