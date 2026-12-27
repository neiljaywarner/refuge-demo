# Technical Architecture

This guide covers the runtime topology, security boundaries, monorepo structure, and CI/CD pipeline for `neiljaywarner/refuge-demo`.

---

## 1. Runtime Network & Container Topology

Only ports **22** (SSH key-only), **80** (HTTP -> HTTPS redirect), and **443** (HTTPS/TLS) are open on the VPS firewall (`ufw`). PostgreSQL (`5432`) and both Serverpod containers (`8080`–`8082`) bind strictly to private Docker bridge networks (`db_net` has `internal: true` so it cannot even initiate outbound internet connections).

```mermaid
flowchart LR
    Browser["Browser / Mobile Web<br/>demo.refugesite.com<br/>bemademo.refugesite.com"] -->|"HTTPS :443 (ACME TLS)"| Caddy["Caddy 2<br/>(web_net, ports 80/443)"]

    subgraph DockerHost["RackNerd 8 GB VPS (/opt/refuge-demo)"]
        Caddy -->|"Static Flutter Web<br/>/srv/sites/demo"| StaticDemo["Static SPA + WASM<br/>(no-cache bootstrap)"]
        Caddy -->|"Static Flutter Web<br/>/srv/sites/bemademo"| StaticBema["Static SPA + WASM<br/>(no-cache bootstrap)"]

        Caddy -->|"/status, /api/* (web_net)"| SrvDemo["refuge-demo-server:8082<br/>(Serverpod 4, Redis OFF)"]
        Caddy -->|"/status, /api/* (web_net)"| SrvBema["bema-demo-server:8082<br/>(Serverpod 4, Redis OFF)"]

        subgraph DbNet["db_net (internal: true, no public port)"]
            SrvDemo -->|"refuge_demo_user<br/>SSL disabled over private bridge"| PG["PostgreSQL 16"]
            SrvBema -->|"bema_demo_user<br/>cross-DB CONNECT revoked"| PG
        end
    end
```

---

## 2. Database & Privilege Isolation Model

Per [Issue #2](https://github.com/neiljaywarner/refuge-demo/issues/2) and [ADR-002](./ADRs.md#adr-002):
- **Shared server, strict logical isolation:** One `postgres:16-alpine` container avoids paying a second 150–300 MB memory/WAL tax on an 8 GB VPS.
- **Least-privilege roles (`NOBYPASSRLS`, `NOSUPERUSER`, `NOCREATEDB`, `NOCREATEROLE`):**
  - `refuge_demo_user` owns `refuge_demo` and has `REVOKE ALL ON DATABASE bema_demo`.
  - `bema_demo_user` owns `bema_demo` and has `REVOKE ALL ON DATABASE refuge_demo`.
  - `REVOKE ALL ON SCHEMA public FROM PUBLIC` ensures zero accidental cross-role leakage.

---

## 3. Repository & Monorepo Layout

```text
.
├── .coderabbit.yaml                # Excludes generated files; conservative PR triggers
├── .github/workflows/ci.yml        # Secret scan, Caddy validate, Docker PG isolation, Flutter BDD + ratchet
├── docs/
│   ├── ops.md                      # VPS bootstrap, deploy, SSH hardening, logs
│   └── wiki/                       # Home, Non-Technical, Music Clubs, K-pop Listening Club, Technical, Caddy vs Nginx vs CF, ADRs, Glossary, Backups
├── infra/
│   ├── .env.example                # Env variable names ONLY (never secrets)
│   ├── Caddyfile                   # Reusable (spa_site) vhosts + WASM-safe routing
│   ├── compose.yaml                # postgres:16-alpine + 2 Serverpod containers + caddy:2-alpine
│   ├── postgres/01-init-isolated-dbs.sh
│   └── scripts/                    # bootstrap_vps.sh, deploy_stack.sh, verify_isolation.sh, seed, reset, backup
├── packages/
│   ├── refuge_core/                # Shared models, rate-limited token guard, seed definitions, API client
│   └── refuge_ui/                  # Shared responsive Flutter UI shell + theme configuration
├── apps/
│   ├── demo/                       # Neutral Refuge Demo entrypoint & BDD specs
│   └── bemademo/                   # BEMA palette entrypoint & BDD specs
├── server/
│   └── refuge_demo_server/         # Decoupled Serverpod 4 service (parameterized per container via env)
└── tool/
    └── check_coverage_ratchet.dart # Prevents test coverage regressions without a brittle 100% gate
```

### Why `server/` Is Decoupled From Root `workspace:`
Dart Pub Workspaces enforce a single shared `pubspec.lock` across members ([Dart Workspaces Docs](https://dart.dev/tools/pub/workspaces)). Because `serverpod` CLI/runtime packages (`analyzer 13.x`) and Flutter code-generation/lint packages (`very_good_analysis` / `patrol_finders` / `analyzer 14.x`) often lag by a minor `analyzer` release, keeping `server/refuge_demo_server` independent while sharing pure-Dart contracts via `path:` references prevents solver deadlocks ([ADR-006](./ADRs.md#adr-006)).

---

## 4. Automated CI Verification (`ubuntu-24.04`)

Every pull request automatically proves:
1. **Zero secrets committed:** Fails if any `.env` file (other than `.env.example`) or AWS/SSH private key pattern appears.
2. **Valid scripts & reverse proxy config:** `bash -n`, `shellcheck -S warning`, and `caddy validate --config /etc/caddy/Caddyfile`.
3. **Real container & database isolation:** Spins up Postgres 16 + both Serverpod containers in Docker Compose, checks distinct `/status` JSON, verifies cross-DB `psql` fails with `permission denied`, and verifies stopping one backend leaves the other healthy.
4. **Static analysis, BDD tests, coverage ratchet & release Web builds:** Runs `dart analyze --fatal-infos`, `flutter test --coverage`, `check_coverage_ratchet.dart`, and `flutter build web --release`.

---

## 5. Single-Source Contracts & Visual Tokens

- **[Proposed Offer & JSON Exporter](./Proposed-Offer-and-JSON-Exporter.md):** `ProposedOffer` constants in `packages/refuge_core` feed both `apps/demo` directly and `packages/refuge_core/generated/proposed_offer.json` via `packages/refuge_core/tool/export_proposed_offer.dart` (`--check` verifies zero drift).
- **[Theme Tokens (`refuge-powersync-demo`)](https://github.com/neiljaywarner/refuge-powersync-demo/blob/main/docs/wiki/Theme-Tokens.md):** `RefugeMetrics` (`ThemeExtension`) + `SensoryMode` (`sage` vs `contrast`) centralize page/card spacing and corner radius tokens without inline hardcoding.
