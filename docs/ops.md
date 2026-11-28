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

## Golf tee sheet (#82)

The golf app lives in `apps/golfclub` and calls `https://demo.refugesite.com`.
Tee times are rows in `club_slots` / `club_signups` on the demo Postgres.
Caddy adds CORS only for `/api/v1/clubs/*`, and only for
`https://refuge-golfclub-demo.web.app` and `https://refuge-runclub-demo.web.app`.
`/status` and `/api/v1/snapshot` are unchanged and stay without that CORS header.

Do not deploy this until Neil says so. The agent does not merge, does not SSH a
production deploy, and does not change live Firestore rules.

After the PR is squash-merged, on the VPS:

```bash
cd /opt/refuge-demo
git pull
bash infra/scripts/deploy_stack.sh
```

That rebuilds `refuge-demo-server` (and the bema container from the same image).
`ensureDemoSchema` adds the club tables with `IF NOT EXISTS` and seeds the six
Cedar Hollow tee times. It does not drop the demo database. Confirm the old
routes, then a signup:

```bash
curl -fsS https://demo.refugesite.com/status
curl -fsS https://demo.refugesite.com/api/v1/snapshot
curl -fsS https://demo.refugesite.com/api/v1/clubs/cedar-hollow/slots
curl -sS -D- -o /tmp/signup.json -X POST \
  -H 'Content-Type: application/json' \
  -H 'Origin: https://refuge-golfclub-demo.web.app' \
  -d '{"clientId":"deploy-check","displayName":"Deploy Check"}' \
  https://demo.refugesite.com/api/v1/clubs/cedar-hollow/slots/cedar-0820/signup
```

The signup response is 200. A fifth distinct client on a full slot is 409
`{"error":"full"}`. An `OPTIONS` preflight from the golf origin returns 204
with `Access-Control-Allow-Origin: https://refuge-golfclub-demo.web.app`.
The same header is absent on `/api/v1/snapshot`.

Then, from a machine logged into Firebase (the VPS is not), in this repo:

```bash
cd apps/golfclub
flutter build web --release --no-wasm-dry-run --pwa-strategy=none
firebase deploy --only hosting --project ministry-demos
```

`firebase.json` targets the existing site `refuge-golfclub-demo`. Do not create
a new site and do not edit Firestore rules. After the hosting deploy, reload
https://refuge-golfclub-demo.web.app and sign up on 8:20 AM. A second browser
sees the count after refresh. Prove it with:

```bash
cd apps/golfclub/e2e
npm install
GOLF_DEMO_URL=https://refuge-golfclub-demo.web.app \
  GOLF_API_BASE=https://demo.refugesite.com \
  npx playwright test
```

The Maestro flow is `apps/golfclub/maestro/tee_sheet.yaml` (`openLink` on the
same hosting URL). It signs up for 8:20 AM, reloads, still sees Signed up,
then cancels.

Local proof without touching production:

```bash
bash infra/scripts/verify_club_slots.sh
```

## Run club RSVPs (#83)

The run club app lives in `apps/runclub` and calls the same club routes.
Lakeside pace groups are more rows in `club_slots`, seeded by the same
`IF NOT EXISTS` schema step. `capacity` is null, so a group does not fill up.
Each group run is its own club slug (`lakeside-saturday`, `lakeside-tuesday`,
`lakeside-thursday`). Signing up for a second pace group in that run moves the
guest, which is the existing one-signup-per-club behavior. A guest can still
be on a different run. CORS for `https://refuge-runclub-demo.web.app` is
already on `/api/v1/clubs/*` only. `/status` and `/api/v1/snapshot` stay
without that header.

Do not deploy this until Neil says so. Do not merge from the agent. Do not
edit live Firestore rules. Do not add DNS. The VPS is not logged into Firebase.

After this PR is squash-merged (it is based on the golf branch, so merge #82
first if that pull request is still open), on the VPS:

```bash
cd /opt/refuge-demo
git pull
bash infra/scripts/deploy_stack.sh
```

That rebuilds `refuge-demo-server`. The schema change is additive. It does not
drop the demo database. Confirm the old routes, the golf sheet, and a Lakeside
RSVP:

```bash
curl -fsS https://demo.refugesite.com/status
curl -fsS https://demo.refugesite.com/api/v1/snapshot
curl -fsS https://demo.refugesite.com/api/v1/clubs/cedar-hollow/slots
curl -fsS https://demo.refugesite.com/api/v1/clubs/lakeside-saturday/slots
curl -sS -D- -o /tmp/rsvp.json -X POST \
  -H 'Content-Type: application/json' \
  -H 'Origin: https://refuge-runclub-demo.web.app' \
  -d '{"clientId":"run-deploy-check","displayName":"Deploy Check"}' \
  https://demo.refugesite.com/api/v1/clubs/lakeside-saturday/slots/lakeside-sat-easy/signup
curl -sSI -X OPTIONS \
  -H 'Origin: https://refuge-runclub-demo.web.app' \
  -H 'Access-Control-Request-Method: POST' \
  https://demo.refugesite.com/api/v1/clubs/lakeside-saturday/slots/lakeside-sat-easy/signup
```

The RSVP is 200 and the JSON `count` matches a later GET of that slot. The
slot `capacity` is null. The preflight is 204 and
`Access-Control-Allow-Origin` is `https://refuge-runclub-demo.web.app`. That
header is absent on `/api/v1/snapshot`. A second signup for
`lakeside-sat-steady` with the same `clientId` moves the guest off Easy.

Then, from a machine logged into Firebase (the VPS is not), in this repo:

```bash
cd apps/runclub
flutter build web --release --no-wasm-dry-run --pwa-strategy=none
firebase deploy --only hosting --project ministry-demos
```

`firebase.json` targets the existing site `refuge-runclub-demo`. Do not create
a new site and do not edit Firestore rules. The built app calls
`https://demo.refugesite.com`. `--pwa-strategy=none` keeps a reload from
serving a stale app shell. After the hosting deploy, reload
https://refuge-runclub-demo.web.app and tap I'm in on Saturday Easy. A second
browser sees the count after refresh. The page says Live when the server
answers, and Can't reach the server when it does not. Prove it with:

```bash
cd apps/runclub/e2e
npm install
npx playwright install chromium
RUNCLUB_DEMO_URL=https://refuge-runclub-demo.web.app \
  RUNCLUB_API_BASE=https://demo.refugesite.com \
  npx playwright test
```

The Maestro flow is `apps/runclub/maestro/rsvp.yaml` (`openLink` on the same
hosting URL). It RSVPs Saturday Easy, reloads, still sees Going, then cancels.

Local proof without touching production:

```bash
bash infra/scripts/verify_club_slots.sh
```

## Per-App Container & Database Isolation

- `refuge-demo-server` runs cleanly as an independent container bound solely to database `refuge_demo` using non-superuser, `NOBYPASSRLS` role `refuge_demo_user`.
- `bema-demo-server` runs independently bound solely to database `bema_demo` using non-superuser, `NOBYPASSRLS` role `bema_demo_user`.
- `caddy` has no blocking `depends_on` backend health requirement so one crashing demo container never prevents the other subdomain from serving traffic.
- Verify engine-boundary cross-DB denial and fault isolation in CI or a disposable local Docker Compose project via:

```bash
bash infra/scripts/verify_isolation.sh
```
