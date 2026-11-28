# Cursor takeover plan

Checked out `main` at `be11494` after `git pull` (2026-11-28). This plan replaces the spike order in `status.md` and `27novminirefugedemospike.md` for the remaining work. The agent squash-merges each green PR on this repo, pulls `main`, and starts the next slice. Waiting for Neil to merge does not leave enough time. Do not merge any other repo, and do not force-push.

Each slice is one feature branch, one conventional commit, and one PR of **10 files or fewer**. Commit trailers use `Part of #N` or `Closes #N`. No secrets, `.env` files, tokens, emails, or passwords in git or in issue comments.

## Already on main (do not redo)

| Merged PR | What landed | Issue |
| --- | --- | --- |
| #13 | VPS bootstrap, Caddyfile, compose, `docs/ops.md`, infra CI | Part of #3 |
| #16 | Wiki, ADR-001–ADR-010, glossary, `status.md` | Closes #14 |
| #17 | Two Serverpod 4 containers, Postgres 16, separate DBs and roles | Closes #2 |
| #18 | Fallback HTML, Caddy routing proof, PII/origin-IP CI gate | Part of #5 |
| #19 | Root workspace, coverage ratchet, `packages/refuge_core` 0.1.0 | Part of #1 |

Still missing: a live TLS deploy, a Flutter web client, backups, seed/reset/token, the BEMA color theme, and Forgejo. `packages/refuge_ui` and `apps/` do not exist yet. The server already serves `GET /status` and `GET /api/v1/snapshot`.

## Rules that bind every slice

- SSH only as `refuge-vps` (key auth, root). Do not change the root password, `ufw`, or `sshd`. If a reboot is required, stop and ask.
- DNS is done (Porkbun A records for `demo`, `bemademo`, `pub`, `auxanotemporarypoc`, `auxanobeta`). Do not edit DNS, the apex, or the wildcard. Do not buy anything.
- Do not put Auxano code, compose, or write-ups in this public repo. `auxanotemporarypoc.refugesite.com` is a later Caddy vhost with its own compose project, network, and database, tracked in the private repo `neiljaywarner/auxano-guild-poc` (#66, #67).
- CI stays green. Keep `tool/check_coverage_ratchet.dart` and `.coverage_baseline` (currently `85.0`). Never add a 100% coverage gate. Do not lower the baseline.
- CI rejects the raw VPS address, personal emails, home-directory paths, and common credential patterns. Do not add any PII, passwords, tokens, or other secrets to this repo, including values the CI scan would miss.
- Off-box backups: Backblaze B2 vs Cloudflare R2 is undecided. Stub the upload. Do not create a bucket.
- BEMA logo, cover, and wordmark stay out until a yes is recorded on #7. Colors only: background `#222222`, surface `#2A2A2A`, text `#FFFFFF`, accent `#DC2626`.
- Stop only for a reboot, a purchase, a secret this session cannot create on the box, or a real design fork. A green PR on this repo is merged by the agent, not left waiting. Generating VPS-only secrets into `/opt/refuge-demo/.env` without printing them is allowed. Reading or echoing that file is not.

## Slice order

User order, which overrides ADR-010's "Forgejo before bemademo" sequencing: go live, walking skeleton, backups, seed/reset/token, BEMA colors, then Forgejo. `apps/bemademo` may use a path dependency on `refuge_ui` until S12.

### S1 — Go live (#5, #6, remaining #3)

Ops on the VPS, not a product PR unless `docker compose up` fails because of a repo bug. If it fails that way, fix it in `fix/live-boot` (10 files or fewer, `Part of #5`), squash-merge it once CI is green, then retry.

```bash
ssh refuge-vps 'cd /opt/refuge-demo && git pull --ff-only'
# Confirm .env exists and mode is 600. Never cat, echo, or log it.
# If it is missing, create it from infra/.env.example with openssl rand values
# redirected into the file, then chmod 600. Do not print the values.
ssh refuge-vps 'cd /opt/refuge-demo && docker compose -f infra/compose.yaml --env-file .env up -d'
curl -fsSI https://demo.refugesite.com | head -n 15
curl -fsSI https://bemademo.refugesite.com | head -n 15
```

**Verify:** both `curl -fsSI` commands succeed (valid TLS, HTTP response, no certificate error). Placeholder HTML is enough. Post the status lines and certificate success as comments on #5 and #6. Comment on #3 that the compose stack is up. Do not close #5 or #6 until the Flutter app is actually served (S3); these comments prove the hostname and TLS criteria.

**Stop if:** `.env` cannot be created without a secret only Neil has, Docker asks for a reboot, or ports 80/443 are taken by something this plan must not reconfigure.

### S2 — Neutral Flutter web client (#1)

Branch `feat/1-demo-web-client`. `Part of #1`.

Files (9):

- `pubspec.yaml` (add `apps/demo` to the workspace)
- `README.md` (local run: dummy env names only, `flutter run -d chrome`)
- `apps/demo/pubspec.yaml`
- `apps/demo/analysis_options.yaml`
- `apps/demo/lib/main.dart`
- `apps/demo/lib/src/demo_shell.dart` (home, placeholder feed, placeholder profile)
- `apps/demo/test/demo_shell_test.dart`
- `apps/demo/web/index.html`
- `apps/demo/web/manifest.json`

The shell calls `RefugeDemoApiClient` (`/api/v1/snapshot`). Tests use the existing offline fixtures. Neutral copy only (Northstar Maker Collective). No BEMA palette, no church or Belong framing.

**Verify:**

```bash
cd apps/demo && flutter test && flutter build web
```

### S3 — Serve the client on demo (#1)

Branch `feat/1-serve-demo-web`. `Closes #1` only if the README run path and CI match the issue. Depends on S2 merged.

Files (4):

- `justfile` (`build-demo-web` copies `apps/demo/build/web` onto the demo docroot the Caddy volume already mounts)
- `infra/scripts/deploy_stack.sh` (publish that build when it exists; keep the HTML fallback otherwise)
- `.github/workflows/ci.yml` (format, analyze, `flutter test`, `flutter build web`; run the existing ratchet on `refuge_core` LCOV; no 100% gate)
- `docs/ops.md` (one short "publish the web build" note)

**Verify:**

```bash
cd apps/demo && flutter test && flutter build web
bash infra/scripts/verify_caddy_routing.sh
```

After merge, redeploy with S1's commands and `curl -fsS https://demo.refugesite.com/` shows the Flutter shell rather than the "Waiting for static Flutter Web" placeholder.

### S4 — Nightly pg_dump and a restore test (#4)

Branch `feat/4-pg-dump-restore`. `Part of #4` (do not close; off-box target is still TBD).

Files (8):

- `infra/scripts/backup_databases.sh` (`pg_dump -Fc` for `refuge_demo` and `bema_demo`, keep 7 daily dumps under `/opt/refuge-demo/backups`)
- `infra/scripts/verify_backup_restore.sh` (restore one dump into a scratch database and check a row)
- `infra/scripts/offbox_sync.sh` (if `OFFBOX_BUCKET_URI` is unset, log a skip and exit 0; if set, upload without printing credentials)
- `infra/systemd/refuge-backup.service`
- `infra/systemd/refuge-backup.timer` (nightly)
- `docs/backups.md`
- `.github/workflows/ci.yml` (run the restore script against the existing compose Postgres)
- `justfile` (one `backup` recipe)

**Verify:**

```bash
bash infra/scripts/verify_backup_restore.sh
bash -n infra/scripts/offbox_sync.sh
```

The restore write-up lives in `docs/backups.md`. No bucket, no credentials, no dump files in git.

### S5 — Fake personas and seed (#8)

Branch `feat/8-seed-personas`. `Closes #8`. Depends on S1's databases existing for the VPS run; CI uses the compose Postgres from the isolation job.

Files (5):

- `infra/postgres/seed/demo.sql` (Maker Collective personas and posts; no religion framing)
- `infra/postgres/seed/bemademo.sql` (fictional study-group personas; no real people)
- `infra/scripts/seed_demo.sh` (one app or `all`; idempotent upsert; `just seed` already calls this name)
- `docs/seed.md` (first names and fake handles only)
- `infra/scripts/verify_seed.sh` (seed twice, counts stay stable)

No emails, phones, photos of real people, or production exports.

**Verify:**

```bash
bash infra/scripts/verify_seed.sh
```

### S6 — Demo reset job (#9)

Branch `feat/9-reset-job`. `Closes #9`. Depends on S5.

Files (5):

- `infra/scripts/reset_demo.sh` (one named app: wipe that app's demo rows and reload its seed inside one transaction; on failure, roll back and leave the other database untouched)
- `infra/scripts/verify_reset.sh`
- `infra/systemd/refuge-reset.service`
- `infra/systemd/refuge-reset.timer` (nightly, both apps, separately)
- `docs/reset.md`

**Verify:**

```bash
bash infra/scripts/verify_reset.sh
```

The script inserts a leftover row, resets that app, asserts the leftover is gone and the seed rows are back, and asserts the other database did not change.

### S7 — Protected token endpoint (#10)

Branch `feat/10-persona-token`. `Closes #10`. ADR-008: persona session, not an open `deviceId` mint. No Stream account is required; empty `DEMO_STREAM_*` returns demo-preview metadata only.

Files (4):

- `server/refuge_demo_server/lib/token_route.dart` (`POST /api/v1/auth/persona-login`, short-lived app-scoped token, per-IP sliding window)
- `server/refuge_demo_server/lib/server.dart` (register the route only)
- `server/refuge_demo_server/test/token_route_test.dart`
- `docs/demo_token.md`

`infra/.env.example` already lists `DEMO_UNLOCK_CODE` and the Stream variable names. Do not add Belong key names.

**Verify:**

```bash
cd server/refuge_demo_server && dart test test/token_route_test.dart
```

The test covers missing unlock → 401, valid demo unlock → 200, burst → 429 with `Retry-After`, and a token for the other app slug → 403.

### S8 — BEMA color tokens (#7)

Branch `feat/7-bema-color-tokens`. `Part of #7`.

Files (6):

- `packages/refuge_ui/pubspec.yaml`
- `packages/refuge_ui/lib/refuge_ui.dart`
- `packages/refuge_ui/lib/src/bema_theme.dart` (`ThemeData`: bg `#222222`, surface `#2A2A2A`, text `#FFFFFF`, accent `#DC2626`)
- `packages/refuge_ui/test/bema_theme_test.dart`
- `pubspec.yaml` (workspace member)
- `docs/themes/bema.md` (palette, system-ui stack, not-affiliated note, logo explicitly withheld)

**Verify:**

```bash
dart test packages/refuge_ui
```

### S9 — bemademo flavor, colors only (#7)

Branch `feat/7-bemademo-app`. `Part of #7` (leave #7 open until logo permission is recorded). Depends on S8. Path dependency on `refuge_ui` for now (see S12). Not a workspace member, matching ADR-006 / ADR-010's "bemademo is downstream."

Files (8):

- `apps/bemademo/pubspec.yaml`
- `apps/bemademo/analysis_options.yaml`
- `apps/bemademo/lib/main.dart`
- `apps/bemademo/lib/src/bema_shell.dart` (same shell as demo, BEMA theme, footer disclaimer)
- `apps/bemademo/test/bema_shell_test.dart`
- `apps/bemademo/web/index.html`
- `apps/bemademo/web/manifest.json`
- `README.md` (not-affiliated sentence)

No image files, no Fireside CDN URLs, no wordmark.

**Verify:**

```bash
cd apps/bemademo && flutter test && flutter build web
git grep -nE 'fireside|cover_medium|header\.jpg' || true
```

The grep must print nothing. After merge, publish the web build the same way as S3 and `curl -fsS https://bemademo.refugesite.com/` shows the disclaimer. Neutral `apps/demo` stays unchanged.

### S10 — Forgejo vhost (#15)

Branch `feat/15-forgejo-vhost`. `Part of #15`. DNS for `pub.refugesite.com` already points at the VPS.

Files (4):

- `infra/compose.yaml` (`forgejo` service: `codeberg.org/forgejo/forgejo:15`, SQLite, internal network only, `INSTALL_LOCK=true`, `DISABLE_REGISTRATION=true`, `REQUIRE_SIGNIN_VIEW=true`, packages enabled)
- `infra/Caddyfile` (`pub.refugesite.com` → Forgejo)
- `infra/.env.example` (variable names only)
- `docs/private_pub_registry.md` (setup, no token values)

**Verify:**

```bash
docker run --rm -v "$PWD/infra/Caddyfile:/etc/caddy/Caddyfile:ro" caddy:2-alpine caddy validate --config /etc/caddy/Caddyfile --adapter caddyfile
docker compose -f infra/compose.yaml config >/dev/null
```

`docker compose config` needs a dummy env with empty-but-present required keys in the shell, not a committed file. Do not print the resolved config if it expands secrets. After merge, bring the service up on the VPS and `curl -fsSI https://pub.refugesite.com` returns a TLS response. Admin credentials are generated into `.env` on the box and not printed.

### S11 — Publish refuge_core and refuge_ui (#15)

Branch `feat/15-forgejo-publish`. `Closes #15`. Depends on S8 (`refuge_ui` exists) and S10.

Files (3):

- `infra/scripts/publish_packages_to_forgejo.sh` (idempotent publish of `refuge_core` and `refuge_ui`)
- `.github/workflows/ci.yml` (ephemeral Forgejo 15, publish, HTTP 200 on both Pub API package URLs; token stays in the job)
- `docs/private_pub_registry.md` (CI proof and the VPS publish command)

**Verify:** the new CI job is green, and locally:

```bash
bash -n infra/scripts/publish_packages_to_forgejo.sh
```

### S12 — Point bemademo at the registry (#15, ADR-010)

Branch `feat/15-bemademo-registry`. `Part of #15`. Depends on S9 and S11. Small on purpose so the theme can ship before Forgejo.

Files (2):

- `apps/bemademo/pubspec.yaml` (hosted `refuge_ui` / `refuge_core` instead of `path:`)
- `docs/private_pub_registry.md` (one paragraph: local dev uses the CI-proven registry URL)

**Verify:**

```bash
cd apps/bemademo && flutter pub get && flutter test
```

If pub get needs a token that cannot be provided without printing it, stop and say so. Do not commit a token.

## Explicitly not slices

- **#11** stays a Neil checklist. SSH and DNS are already done. This plan does not change passwords, `ufw`, `sshd`, RackNerd 2FA, or Porkbun. B2/R2 and the BEMA logo reply stay unchecked there.
- **#12** stays open until the child issues above are actually closed.
- **Auxano** is not a slice in this repo.
- **PowerSync, Redis, logo artwork, Belong production, and a second Postgres container** stay out, per ADR-003, ADR-004, and ADR-005.

## After each execution slice

Three lines: what shipped, the proof (URL or command output), what is next. Squash-merge the green PR, pull `main`, then start the next slice.

Prepend that same proof to the reverse-chronological log in `28nov_1218am_status_and_progress.md`, and refresh the TLDR, WIP, and Waiting sections in place. Follow `.cursor/rules/`.
