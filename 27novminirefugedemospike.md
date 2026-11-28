# 27 Nov Mini-Refuge Demo Walking-Skeleton Spike (`27novminirefugedemospike.md`)

> **Last Updated:** `2026-11-27 23:23 CT` · **Target Repo:** [`neiljaywarner/refuge-demo`](https://github.com/neiljaywarner/refuge-demo) · **Epic:** `#12`
> **Live Progress Board:** [`status.md`](./status.md) · **Full Documentation & ADRs:** [`docs/wiki/Home.md`](./docs/wiki/Home.md)

---

## 1. TL;DR

- **Mission:** Ship an open-source, zero-secret walking skeleton of the Refuge community platform at [`https://demo.refugesite.com`](https://demo.refugesite.com) (neutral community demo), stand up a private self-hosted **Forgejo 15 LTS Pub Registry (`https://pub.refugesite.com`)** (`#15`), and then ship [`https://bemademo.refugesite.com`](https://bemademo.refugesite.com) (`#7`, `#6`) consuming published `refuge_core` & `refuge_ui` packages (with unofficial BEMA dark/red palette skin, **zero BEMA artwork/logos** until permission is granted).
- **Decided Stack:** Flutter Web (static files) -> **Caddy 2** (automatic HTTPS + SPA/WASM routing) -> **Two isolated Serverpod 4 containers** (`refuge-demo-server`, `bema-demo-server`) -> **One shared Postgres 16 container** with **separate databases & non-superuser logins** (`refuge_demo`/`refuge_demo_user` and `bema_demo`/`bema_demo_user`). Redis OFF; PowerSync out of scope for v1.
- **Exact Ticket Execution Order:** `#3 -> #14 -> #2 -> #5 -> #1 -> #8 -> #9 -> #10 -> #4 -> #15 (Private Forgejo Pub Server at pub.refugesite.com) -> #7 & #6 (bemademo consuming published refuge_core & refuge_ui)` -> Live VPS Deploy.
- **Strict Guardrails:**
  - Never commit secrets, emails, real users, or Belong credentials/data.
  - Small PRs (`<= 10 files`), ticket-driven branches, non-decreasing LCOV **coverage ratchet** (no brittle 100% gate), and **BDD (`patrol_finders` + `.feature` specs)** for UI verification.
  - **Ask First** before spending money (Backblaze B2 / Cloudflare R2 for `#4`, demo Stream Video account for `#10`), editing Porkbun DNS, touching `neiljaywarner/refuge`, or shipping BEMA artwork (`#7`).

---

## 2. Executive Summary & Architecture Snapshot

| Layer | Locked Choice | Why (Full Citations in [`docs/wiki/ADRs.md`](./docs/wiki/ADRs.md)) |
| :--- | :--- | :--- |
| **Edge Proxy & TLS** | **Caddy 2** (`caddy:2-alpine`) | Automatic Let's Encrypt TLS, built-in ACME renewal, clean reverse-proxy & SPA routing without Certbot cron plumbing. |
| **Backend** | **Serverpod 4** (`4.1.2`, Redis OFF) | One container per demo so one site can restart or crash without touching the other. |
| **Database** | **PostgreSQL 16** (`postgres:16-alpine`) | Single container on private Docker `db_net` (port `5432` never public); separate DBs + non-superuser logins (`NOBYPASSRLS`) revoke cross-DB `CONNECT`. |
| **Private Package Registry** | **Forgejo 15 LTS** (`pub.refugesite.com`, `#15`) | Publishes `refuge_core` & `refuge_ui` cleanly so `apps/bemademo` consumes real hosted private packages (`ADR-010`). |
| **Frontend & Monorepo** | **Flutter Web** (`packages/`, `apps/demo`) + decoupled `server/` & downstream `apps/bemademo` | Shared `refuge_core` & `refuge_ui`; `server/` decoupled from Flutter `workspace:` so `analyzer` pins never collide. |
| **Themes & Seed Data** | Neutral `demo` + BEMA `#222222`/`#DC2626` skin (`#7`) + fictional personas (`#8`) | Clearly fictional personas only; BEMA site displays visible `"Unofficial fan/demo theme"` notice and uses zero official artwork without written permission. |
| **Ops, Reset & Backups** | Systemd nightly reset (`#9`) + `pg_dump -Fc` & tested scratch `pg_restore` (`#4`) | Per-app atomic reset inside a DB transaction; nightly dump verified via real restore test before off-box upload target is wired. |
| **Testing & CI** | GitHub Actions (`ubuntu-24.04`) + BDD `patrol_finders` + Coverage Ratchet | Validates Caddyfile, real Docker Postgres isolation, double-seed idempotency, transactional reset, `401`/`200`/`429` mint throttling, backup/restore, Forgejo Pub publish, and Flutter Web release builds. |

---

## 3. GitHub Issues Active & Queue (`neiljaywarner/refuge-demo`)

| Order | Issue | Title | Current State | Verification Proof Required |
| :---: | :---: | :--- | :---: | :--- |
| **—** | `#12` | Epic: walking skeleton for `demo` & `bemademo` | `IN-PROGRESS` | 1-paragraph progress comment posted after each issue |
| **—** | `#11` | Manual setup checklist | `PARTIAL` | SSH + DNS done; post-spike B2/R2, Stream, & BEMA logo choices |
| **1** | `#3` | RackNerd 8 GB VPS hosting behind Caddy | `PR #13 MERGED` | `infra-validate` CI green; stays open until live VPS deploy |
| **2** | `#2` | Isolated Serverpod containers & PG 16 DBs/logins | `IN-PROGRESS` | `verify_isolation.sh` proves cross-DB denial + fault isolation |
| **3** | `#5` | `demo.refugesite.com` vhost, fallback HTML & TLS check | `PENDING` | HTTP/2 `200` + valid Let's Encrypt cert |
| **4** | `#1` | Neutral `apps/demo` + shared `refuge_core`/`refuge_ui`, coverage ratchet & CI | `PENDING` | `flutter analyze`, BDD `patrol_finders` tests, ratchet, `build web` |
| **5** | `#8` | Seed fake personas & demo content | `PENDING` | `just seed` runs twice idempotently with fictional personas only |
| **6** | `#9` | Nightly per-app demo-reset job | `PENDING` | Reset wipes ad-hoc rows in 1 DB while leaving the other intact |
| **7** | `#10` | Protect demo token/mint endpoint | `PENDING` | CI proves `401` unauthenticated, `200` scoped session, `429` burst |
| **8** | `#4` | Nightly off-box `pg_dump` backups + tested restore | `PENDING` | CI proves `pg_dump` + `pg_restore` into scratch DB; stays open for B2/R2 |
| **9** | `#15` | Self-hosted **Forgejo 15 LTS private pub registry** (`pub.refugesite.com`) | `PENDING` | CI publishes `refuge_core` & `refuge_ui` to Forgejo and resolves HTTP `200` |
| **10–11** | `#7`, `#6` | `apps/bemademo` consuming private-registry packages + BEMA palette & vhost | `PENDING` | BDD tests prove `#222222`/`#DC2626`, disclaimer, zero logo, private-pub deps |

---

## 4. Milestones & Mini-Milestones (Reverse-Chronological Tracking)

| ID | Milestone | Issues | Start | End / ETA | Status | Proof & Waiting On |
| :---: | :--- | :---: | :---: | :---: | :---: | :--- |
| **M9** | Live VPS Deploy, HTTPS Smoke & Tag `v0.0.1-spike` | `#3,#5,#6,#15,#12` | `~00:12` | `~00:19` | `PENDING` | Live `docker compose ps` + HTTPS `200` across all URLs |
| **M8** | `apps/bemademo` via Private Pub Registry + BEMA Theme & Vhost | `#7`, `#6` | `~00:05` | `~00:12` | `PENDING` | Waiting on `M7` (`#15`) |
| **M7** | Forgejo 15 LTS Private Pub Server (`pub.refugesite.com`) + Package Publish | `#15` | `~23:57` | `~00:05` | `PENDING` | Waiting on `M6` (`#4`) |
| **M6** | Nightly Backup + Tested Scratch Restore | `#4` | `~23:53` | `~23:57` | `PENDING` | Waiting on `M5` |
| **M5** | Seed (`#8`), Transactional Reset (`#9`), Protected Mint (`#10`) | `#8–#10` | `~23:43` | `~23:53` | `PENDING` | Waiting on `M4` |
| **M4** | Monorepo (`refuge_core`, `refuge_ui`, neutral `apps/demo`) + BDD | `#1` | `~23:33` | `~23:43` | `PENDING` | Waiting on `M3` |
| **M3** | Neutral `demo.refugesite.com` Hostname Vhost & TLS Script | `#5` | `~23:30` | `~23:33` | `PENDING` | Waiting on `M2` |
| **M2** | Dual Serverpod 4 Containers & Isolated PG 16 DBs/Roles | `#2` | `23:12` | `~23:30` | `IN-PROGRESS` | `dart:analyze_files` = 0 errors; Docker CI + CodeRabbit next |
| **M1b** | In-Repo Wiki, 10 ADRs, Caddy vs. Nginx vs. Cloudflare, Glossary | `#14` | `23:17` | `~23:25` | `IN-PROGRESS` | Publishing `docs/wiki/` + `status.md` + `27novminirefugedemospike.md` |
| **M1** | VPS Bootstrap, WASM-Safe `Caddyfile`, `.env.example`, CI Gate | `#3` | `23:08` | `23:12` | `COMPLETE` | Merged [PR #13](https://github.com/neiljaywarner/refuge-demo/pull/13) (`dd24e7c5`) |

---

## 5. FAQ

- **Why Caddy instead of Nginx or Cloudflare Tunnel?**
  Caddy 2 issues and renews Let's Encrypt TLS certificates automatically with a ~20-line readable config and zero Certbot cron jobs, while letting Porkbun keep existing apex/wildcard parking untouched. See [`docs/wiki/Caddy-vs-Nginx-vs-Cloudflare.md`](./docs/wiki/Caddy-vs-Nginx-vs-Cloudflare.md).
- **Why one shared Postgres container with two databases instead of one database with `tenant_slug`?**
  Separate databases and non-superuser roles enforce isolation at the database engine boundary (`permission denied` at `CONNECT` time), so an application bug in one demo cannot read or overwrite the other demo's tables, and each database can be reset or restored independently. See [`docs/wiki/ADRs.md`](./docs/wiki/ADRs.md#adr-002).
- **Why build Forgejo (`pub.refugesite.com`) before `bemademo`?**
  Publishing `refuge_core` and `refuge_ui` to a private Pub server first proves `apps/bemademo` genuinely consumes packaged libraries cleanly across repository boundaries (`ADR-010`).
- **Why is PowerSync out of scope for the first walking skeleton?**
  PowerSync requires a logical replication slot and a separate sync instance per database. Deferring it eliminates startup-race complexity while letting the HTTP/Serverpod slice ship cleanly and reliably first.
- **Why a coverage ratchet instead of a hard 100% test coverage gate?**
  Enforcing 100% coverage traps teams in chasing untestable main entrypoints and platform wrappers. A ratchet guarantees coverage never regresses on new code without blocking meaningful shipping.

---

## 6. Troubleshooting

| Symptom | Cause | Fix |
| :--- | :--- | :--- |
| Browser shows `WebAssembly.instantiate(): expected magic word` on `/post/<id>` | SPA fallback served `index.html` instead of `sqlite3.wasm` or `.js` | Match `@static path *.wasm *.js *.mjs *.css *.json` with `file_server` *before* `try_files {path} /index.html` in `infra/Caddyfile`. |
| Users stick on an old Flutter Web UI after deploy | Browser cached `flutter_bootstrap.js` or `flutter_service_worker.js` | Keep `Cache-Control: no-cache, no-store, must-revalidate` on `/index.html`, `/flutter_bootstrap.js`, and `/flutter_service_worker.js`. |
| Cross-app SQL query fails with `permission denied for database` | Expected isolation enforcement in `01-init-isolated-dbs.sh` | Connect `refuge_demo_user` strictly to `refuge_demo` and `bema_demo_user` strictly to `bema_demo`. |
| `dart pub get` fails with `analyzer` version conflict in monorepo | Mixing `serverpod` (`server/`) inside Flutter `workspace:` constraints | Keep `server/refuge_demo_server` outside root `workspace:` and depend on shared packages via `path:` references. |
