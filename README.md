# refuge-demo

Open-source walking skeleton of the [Refuge](https://github.com/neiljaywarner/refuge) community platform: a Flutter Web client backed by self-hosted [Serverpod 4](https://serverpod.dev) and isolated [PostgreSQL 16](https://www.postgresql.org/) databases behind [Caddy 2](https://caddyserver.com/).

> **Public Sandbox Notice:** This repository contains zero secrets, zero real member data, and zero Belong production credentials. It is separate from the older Supabase POC at `neiljaywarner/refuge_demo`.

---

## Live Status, Plan & Documentation Wiki

| Resource | Purpose |
| :--- | :--- |
| **[`3dec_status.md`](./3dec_status.md)** | Active Dec status snapshot across Forgejo `pub.refugesite.com` (`#15`), `demo.refugesite.com`, and `refuge-powersync-demo` |
| **[`28nov_pm_plan_and_status.md`](./28nov_pm_plan_and_status.md)** | Living Saturday PM execution hub: TL;DR, reverse-chronological log, milestones, next 7 slices, FAQ, troubleshooting, Appendix A (CI + all MCP tools), and Appendix M (manual/visual checklist) |
| **[`demo_readiness_all_demo_grades.md`](./demo_readiness_all_demo_grades.md)** | Readiness grades & roadmaps across all 6 tracks (`demo`, `salesdemo`, `bemademo`, `golfclub`, `runclub`, Cohort Guild contract) |
| **[`refuge_packages_status.md`](./refuge_packages_status.md)** | Status, target SemVer, Forgejo `pub.refugesite.com` (`#15`) readiness, ETAs & next 3 actions for every Refuge package/module |
| **[`status.md`](./status.md)** | Live sprint tracker, milestones, priority GitHub issues queue, and reverse-chronological progress log |
| **[`28nov_1218am_status_and_progress.md`](./28nov_1218am_status_and_progress.md)** | Chronological takeover handoff log |
| **[`AGENTS.md`](./AGENTS.md)** | Repo engineering guidelines, MCP-first GitHub/Maestro/Marionette/Patrol/Dart workflows & ticket-driven BDD rules |
| **[`27novminirefugedemospike.md`](./27novminirefugedemospike.md)** | Master spike execution plan, architecture snapshot, FAQ, and troubleshooting guide |
| **[`docs/wiki/Home.md`](./docs/wiki/Home.md)** | Full documentation hub (Non-Technical Tour, Technical Architecture, **Caddy vs. Nginx vs. Cloudflare**, **10 ADRs**, Backups, K-pop Listening Club, and **Glossary**) |
| **[`docs/ops.md`](./docs/ops.md)** | VPS bootstrap, deploy, SSH hardening, and operational commands |
| **[`docs/wiki/Backups.md`](./docs/wiki/Backups.md)** | Nightly off-box Postgres backups to Cloudflare R2: scope, cost, RPO/RTO, setup, and tested restore |
| **[`docs/wiki/K-pop-Listening-Club.md`](./docs/wiki/K-pop-Listening-Club.md)** | Invite-only Starlight Listening Club, Demo Mode, and preteen safety with persisted moderation |
| **[`docs/private_pub_registry.md`](./docs/private_pub_registry.md)** | Self-hosted Forgejo 15 private Pub registry (`pub.refugesite.com`), token scoping, and publishing CLI guide |

---

## Demo Sites & Strict Isolation

| Site | Theme & Personas | Isolation Boundary |
| :--- | :--- | :--- |
| [`https://demo.refugesite.com`](https://demo.refugesite.com) | Neutral community (*"Northstar Maker Collective"*, no church/Belong framing) | Dedicated `refuge-demo-server` container + `refuge_demo` DB (`refuge_demo_user`) |
| [`https://bemademo.refugesite.com`](https://bemademo.refugesite.com) | Dark/red fan theme (`#222222` / `#DC2626`) after [BEMA Discipleship](https://www.bemadiscipleship.com/) *(unofficial demo notice; zero official artwork without permission)* | Dedicated `bema-demo-server` container + `bema_demo` DB (`bema_demo_user`) |

Each demo runs in its own Serverpod 4 container and its own least-privilege PostgreSQL database and login — **never** sharing rows via a `tenant_slug` column. PowerSync offline sync and Redis remain off/deferred for the initial walking skeleton.

## Run the neutral web client

From a checkout of this repo, with the Flutter SDK installed:

```bash
cd apps/demo
flutter run -d chrome
```

No env file is required. The shell calls `/api/v1/snapshot` on the same origin and, if that call fails, shows the offline maker-collective fixtures. Optional dummy name only (leave it empty; do not put a secret here):

```bash
DEMO_API_BASE_URL=
```

You should see **Northstar Maker Collective**, a placeholder feed, and a placeholder profile. BEMA colors and artwork are not part of this app.

---

## Repository Layout

```text
.
├── .coderabbit.yaml         # CodeRabbit config (excludes generated files)
├── .githooks/pre-push       # Local dart format + dart analyze before push
├── .github/workflows/ci.yml # Automated secret checks, Caddy validation, Docker isolation & tests
├── docs/                    # Ops runbooks & full Wiki (ADRs, Glossary, Caddy comparison)
├── infra/                   # Caddyfile, compose.yaml, .env.example (names only), PG init, scripts, backup timer (see infra/README.md)
├── packages/                # Shared Dart/Flutter packages (`refuge_core`, `refuge_ui`)
├── apps/                    # demo & bemademo Flutter Web clients
└── server/                  # Self-hosted Serverpod 4 backend
```

Enable the local pre-push hook once per clone with `git config core.hooksPath .githooks`. It runs `dart format --output=none --set-exit-if-changed` and `dart analyze` on Dart packages touched by the push.

---

## What Is Proven in CI vs. Design-Only (`#112`)

- **Proven in CI (`verify_isolation.sh` + `verify_cross_tenant_isolation.dart`):** Separate Serverpod 4 containers (`refuge-demo-server` and `bema-demo-server`), separate least-privilege PostgreSQL databases/logins (`refuge_demo` / `bema_demo`), PowerSync publication + `powersync_storage` isolation, colliding-ID transactional `POST /api/v1/sync/batch` isolation, and per-tenant feature gating across `/status`, `/api/v1/snapshot`, `/api/v1/clubs/**` (`403`), `/api/v1/sync/batch` (`403`), and Flutter Web UI (`patrolWidgetTest`).
- **Deferred / Planned Follow-Ups:** Runtime live Postgres RLS enforcement across shared multi-tenant tables (`refuge_powersync_demo` owns the canonical end-to-end PowerSync client showcase) and VPS multi-host Caddy smoke verification when credentials/SSH are active.

## Sibling Repositories

- [`neiljaywarner/refuge-powersync-demo`](https://github.com/neiljaywarner/refuge-powersync-demo) — Public MIT Sanctuary offline-first PowerSync + Serverpod demo
- [`neiljaywarner/refuge-salesdemo`](https://github.com/neiljaywarner/refuge-salesdemo) — Static pricing and marketing showcase site
- [`neiljaywarner/refuge-club-demos`](https://github.com/neiljaywarner/refuge-club-demos) — Golf, Tennis, and Run club UI verticals
- [`neiljaywarner/refuge`](https://github.com/neiljaywarner/refuge) — Separate production Belong app (strictly isolated from all demo configs and hosts)

## Related Context

- Umbrella Epic: [#12](https://github.com/neiljaywarner/refuge-demo/issues/12)
- Isolation Tracking Issue: [#112](https://github.com/neiljaywarner/refuge-demo/issues/112)
- Background architecture thread: [neiljaywarner/refuge#910](https://github.com/neiljaywarner/refuge/issues/910)
