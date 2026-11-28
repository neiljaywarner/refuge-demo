# Architecture Decision Records (ADRs)

This document records the key architectural decisions made for `neiljaywarner/refuge-demo` (27 Nov 2026), including rejected alternatives, trade-offs, and citations.

---

## ADR-001: Use Caddy 2 for Reverse Proxy & Automatic HTTPS {#adr-001}
- **Status:** Accepted (`#3`, `#5`, `#6`)
- **Context:** We need HTTPS termination, HTTP->HTTPS redirects, static Flutter Web SPA hosting, and reverse-proxying for `demo.refugesite.com` and `bemademo.refugesite.com` on Ubuntu 24.04 with DNS hosted at Porkbun.
- **Options Considered:**
  1. Nginx + Certbot sidecar container
  2. Cloudflare Proxy / `cloudflared` (requires switching authoritative nameservers)
  3. **Caddy 2 (`caddy:2-alpine`)**
- **Decision:** Use **Caddy 2**.
- **Consequences:** Single 35-line `infra/Caddyfile` handles ACME certificates, `zstd`/`gzip`, strict `no-cache` headers for Flutter Web bootstrap scripts, and static `.wasm` routing before `try_files`. Can be fronted by Cloudflare later with zero app changes.
- **Citations:** [Caddy Automatic HTTPS](https://caddyserver.com/docs/automatic-https) · [Let's Encrypt ACME](https://letsencrypt.org/how-it-works/)

---

## ADR-002: Per-App Serverpod Containers & Separate Postgres Databases/Logins (No `tenant_slug` Sharing) {#adr-002}
- **Status:** Accepted (`#2`)
- **Context:** Both `demo` and `bemademo` share one VPS. Sharing one database with a `tenant_slug` column introduces risk of cross-demo leaks, coupled restarts, and entangled nightly resets.
- **Decision:** Run **two separate Serverpod 4 containers** (`refuge-demo-server`, `bema-demo-server`) connecting to **one Postgres 16 container** that enforces **separate databases and least-privilege roles** (`refuge_demo`/`refuge_demo_user`, `bema_demo`/`bema_demo_user`) with `NOBYPASSRLS`, `NOSUPERUSER`, and explicit `REVOKE ALL ON DATABASE ...` across roles.
- **Consequences:** Restarting or resetting `demo` leaves `bemademo` completely untouched; cross-DB SQL access fails at the PostgreSQL engine layer (`permission denied`).
- **Citations:** [PostgreSQL Roles & Privileges](https://www.postgresql.org/docs/16/user-manag.html)

---

## ADR-003: Single Shared PostgreSQL 16 Container (vs. Two PG Containers) on 8 GB VPS {#adr-003}
- **Status:** Accepted (`#2`)
- **Context:** Running two completely separate Postgres containers duplicates shared buffers, WAL buffers, and background workers on an 8 GB VPS while offering no extra security beyond separate non-superuser logins/databases inside one internal-only `db_net` container.
- **Decision:** Use **one `postgres:16-alpine` container** on Docker `db_net` (`internal: true`, port `5432` never published to the host).
- **Consequences:** Saves ~200–400 MB baseline RAM and simplifies nightly `pg_dump` orchestration while retaining strict DB-level isolation. Splitting onto two separate Postgres servers later requires only changing two env vars.

---

## ADR-004: Self-Hosted Serverpod 4 With Redis Disabled for Walking Skeleton {#adr-004}
- **Status:** Accepted (`#1`, `#2`)
- **Context:** Serverpod 4 supports Redis for multi-instance pub/sub and caching, which is unnecessary for single-instance demo containers.
- **Decision:** Set `SERVERPOD_REDIS_ENABLED=false` and `SERVERPOD_FUTURE_CALL_ENABLED=false` in `infra/compose.yaml`.
- **Consequences:** Fewer moving parts, lower RAM usage, faster container startup, and simpler ops. Redis can be enabled in minutes if horizontal scaling is ever needed.
- **Citations:** [Serverpod Documentation](https://docs.serverpod.dev/)

---

## ADR-005: Defer PowerSync Offline-First Sync From Day-1 Walking Skeleton {#adr-005}
- **Status:** Accepted (`#1`, `#12`)
- **Context:** PowerSync Open Edition replicates one Postgres publication per instance and adds WAL retention tuning, JWKS synchronization, and multi-container boot sequencing.
- **Decision:** Keep PowerSync out of scope for v1 (`v0.0.1-spike`). Deliver a clean HTTP/Serverpod 4 + Flutter Web slice first.
- **Consequences:** Compresses time-to-live-HTTPS by ~25 minutes and removes cold-boot race surfaces. Each isolated DB can adopt its own PowerSync instance cleanly in a future milestone.
- **Override (2026-11-28):** Neil overrode this deferral for one neutral-demo proof (#34). The decision above still deferred PowerSync from the day-1 skeleton. The proof is a self-hosted Open Edition service in compose, one `maker_messages` table, one offline write, and a second client read. No PowerSync Cloud.

---

## ADR-006: Monorepo Layout With `server/` Decoupled From Flutter `workspace:` {#adr-006}
- **Status:** Accepted (`#1`)
- **Context:** Dart Pub Workspaces enforce a single shared `pubspec.lock`. Serverpod packages and Flutter test/lint generators frequently pin adjacent major versions of `package:analyzer` (empirically observed: `serverpod_cli 4.1.2` on `analyzer 13.3.0` vs. `very_good_cli` on `analyzer 14.7.0`).
- **Decision:** Group `packages/refuge_core`, `packages/refuge_ui`, `apps/demo`, and `apps/bemademo` in the root Dart workspace, while keeping `server/refuge_demo_server` independent (consuming shared contracts via `path:` if needed).
- **Consequences:** Zero `dart pub get` solver deadlocks in CI and local builds while preserving a single cohesive repository for CodeRabbit reviews.
- **Citations:** [Dart Pub Workspaces](https://dart.dev/tools/pub/workspaces)

---

## ADR-007: Non-Decreasing Coverage Ratchet + BDD `patrol_finders` (No 100% Cliff) {#adr-007}
- **Status:** Accepted (`#1`)
- **Context:** Requiring `--min-coverage 100` in CI wastes developer/agent cycles on thin `main.dart` entrypoints and web platform wiring.
- **Decision:** Pair human-readable Gherkin `.feature` specs with `patrol_finders` widget tests (`patrolWidgetTest`) and enforce a **coverage ratchet** (`tool/check_coverage_ratchet.dart`) that excludes generated files and fails only if coverage regresses below `.coverage_baseline`.
- **Consequences:** High-signal behavior confidence with zero coverage-chasing busywork.
- **Citations:** [Patrol Finders](https://patrol.leancode.co/)

---

## ADR-008: Rate-Limited, App-Scoped Persona Sessions for Demo Token Mint (Never Belong Keys) {#adr-008}
- **Status:** Accepted (`#10`)
- **Context:** An unauthenticated `deviceId -> JWT/Stream token` endpoint on a public hostname lets bots mint tokens freely or exhaust video quotas.
- **Decision:** Require a persona session issued via `/api/v1/auth/persona-login`, enforce sliding-window per-IP/session rate limiting (`HTTP 429` + `Retry-After`), bind tokens to `appSlug` (`demo` vs. `bemademo`, rejecting cross-app tokens with `403`), and read optional demo-only `DEMO_STREAM_*` creds solely from `/opt/refuge-demo/.env` (falling back to signed demo-preview metadata when unset).
- **Consequences:** Zero Belong credentials anywhere in the stack, automated CI proof for `401`/`200`/`429`, and safe public demo posture.

---

## ADR-009: Atomic Per-App Nightly Reset & Per-DB `pg_dump` With Verified `pg_restore` {#adr-009}
- **Status:** Accepted (`#4`, `#9`)
- **Context:** Unverified backups are wishful thinking, and shared resets risk wiping the wrong demo or leaving half-applied state on failure.
- **Decision:** Wrap each demo's reset (`demo` | `bemademo`) inside a single Postgres transaction (rolling back cleanly on error) and pair nightly `pg_dump -Fc` with an automated `pg_restore` scratch verification test (`verify_backup_restore.sh`), gating off-box B2/R2 sync on explicit storage credentials (`OFFBOX_BUCKET_URI`).
- **Consequences:** Guaranteed recoverable backups and safe independent demo resets.
- **Citations:** [PostgreSQL `pg_dump` Docs](https://www.postgresql.org/docs/16/app-pgdump.html) · [`pg_restore` Docs](https://www.postgresql.org/docs/16/app-pgrestore.html)

---

## ADR-010: Self-Hosted Forgejo 15 LTS Private Pub Registry (`pub.refugesite.com`) Before `bemademo` {#adr-010}
- **Status:** Accepted (`#15`, `#7`, `#6`)
- **Context:** Keeping `apps/bemademo` strictly downstream of shared packages (`refuge_core`, `refuge_ui`) proves our package boundaries work across separate repositories and private registries before future apps split out.
- **Decision:** Deploy **Forgejo 15 LTS** (`codeberg.org/forgejo/forgejo:15`, SQLite, ~150 MB RAM, `INSTALL_LOCK=true`, `DISABLE_REGISTRATION=true`, `REQUIRE_SIGNIN_VIEW=true`) behind Caddy at `pub.refugesite.com` right after `#4`, publish `refuge_core 0.1.0` & `refuge_ui 0.1.0`, and build `apps/bemademo` (`#7`, `#6`) outside the root `workspace:` consuming those hosted private-registry packages.
- **Consequences:** Proves real private `dart pub publish` + `flutter pub get` resolution end-to-end at `$0` extra hosting cost, with a trivial 1-URL swap if moving to OnePub or another registry later.
- **Citations:** [Forgejo Pub Package Registry Docs](https://forgejo.org/docs/latest/user/packages/pub/) · [Dart Private Package Repositories](https://dart.dev/tools/pub/custom-package-repositories)
