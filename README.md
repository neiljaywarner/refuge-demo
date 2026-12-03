# refuge-demo

Open-source walking skeleton of the [Refuge](https://github.com/neiljaywarner/refuge) community platform: a Flutter Web client backed by self-hosted [Serverpod 4](https://serverpod.dev) and isolated [PostgreSQL 16](https://www.postgresql.org/) databases behind [Caddy 2](https://caddyserver.com/).

> **Public Sandbox Notice:** This repository contains zero secrets, zero real member data, and zero Belong production credentials. It is separate from the older Supabase POC at `neiljaywarner/refuge_demo`.

---

## Live Status, Plan & Documentation Wiki

| Resource | Purpose |
| :--- | :--- |
| **[`status.md`](./status.md)** | Live sprint tracker, milestones, GitHub issues queue, and reverse-chronological progress log |
| **[`27novminirefugedemospike.md`](./27novminirefugedemospike.md)** | Master execution plan, architecture snapshot, FAQ, and troubleshooting guide |
| **[`docs/wiki/Home.md`](./docs/wiki/Home.md)** | Full documentation hub (Non-Technical Tour, Technical Architecture, **Caddy vs. Nginx vs. Cloudflare**, **9 ADRs**, and **Glossary**) |
| **[`docs/ops.md`](./docs/ops.md)** | VPS bootstrap, deploy, SSH hardening, and operational commands |
| **[`docs/wiki/Backups.md`](./docs/wiki/Backups.md)** | Nightly off-box Postgres backups to Cloudflare R2: scope, cost, RPO/RTO, setup, and tested restore |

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
├── .github/workflows/ci.yml # Automated secret checks, Caddy validation, Docker isolation & tests
├── docs/                    # Ops runbooks & full Wiki (ADRs, Glossary, Caddy comparison)
├── infra/                   # Caddyfile, compose.yaml, .env.example (names only), PG init, scripts, backup timer (see infra/README.md)
├── packages/                # Shared Dart/Flutter packages (coming in #1)
├── apps/                    # demo & bemademo Flutter Web clients (coming in #1 & #7)
└── server/                  # Self-hosted Serverpod 4 backend (coming in #2)
```

---

## Related Context

- Umbrella Epic: [#12](https://github.com/neiljaywarner/refuge-demo/issues/12)
- Background architecture thread: [neiljaywarner/refuge#910](https://github.com/neiljaywarner/refuge/issues/910)
