# Refuge Packages & Feature Modules Status (`refuge_packages_status.md`)

> **Cross-Linked Hub:** [3 Dec Status (`3dec_status.md`)](./3dec_status.md) · [Saturday PM Plan & Status (`28nov_pm_plan_and_status.md`)](./28nov_pm_plan_and_status.md) · [All Demo Grades (`demo_readiness_all_demo_grades.md`)](./demo_readiness_all_demo_grades.md) · [Sprint Tracker (`status.md`)](./status.md) · [Live Handoff (`28nov_1218am_status_and_progress.md`)](./28nov_1218am_status_and_progress.md) · [README](./README.md) · [Wiki Home](./docs/wiki/Home.md) · [Private Pub Guide](./docs/private_pub_registry.md)
>
> **Last Updated:** `2026-12-27 00:45 CT` (`America/Chicago`) · **Registry ADR:** `ADR-010` (`#15` Forgejo 15 LTS `pub.refugesite.com`) · Music Clubs wiki notes are on `#259`, merged with `main` at `39dd0b1`. This docs slice does not change package versions.

---

## 1. Publishing Philosophy & Registry Reality

- **Target Distribution (`#15`, `ADR-010`):** Shared Refuge Dart/Flutter modules publish to our self-hosted **Forgejo 15 LTS private `pub.dev` registry** at `https://pub.refugesite.com` with strict **SemVer** (`MAJOR.MINOR.PATCH`), a clean `CHANGELOG.md`, a runnable `README.md`, and passing CI + coverage ratchet (`>= 85%`).
- **Dec 6 Registry State:** `PR #106` (`46c8d83`, `Closes #15`) merged the Forgejo 15 LTS compose service, `pub.refugesite.com` Caddy block, pure-Dart `tool/forgejo_pub_cli.dart`, `verify_forgejo_pub.sh` CI Docker proof, and `docs/private_pub_registry.md` to `main`. Workspace apps currently consume shared packages via **Dart Pub Workspace path dependencies** (`packages/*`) until the live VPS safe-append and initial publish complete.
- **Core Boundary Rule:** `packages/refuge_core` stays strictly **tenant-neutral and pure Dart** — zero faith/church/club-specific hardcoded strings, zero Mux SDK imports, and zero Firebase UI lock-in. Domain packs and optional adapters live in dedicated packages (`refuge_mux`, `refuge_stream_call`, `refuge_courses`, `tenants/<slug>/template.json`).

---

## 2. Portfolio Module Matrix

| Module / Package | Package Path (or Planned) | State | Current -> Target SemVer | `CHANGELOG` & `README` Ready? | Forgejo Published? | Demos Supported | Next Milestone / Condition |
| :--- | :--- | :---: | :---: | :---: | :---: | :--- | :--- |
| **`refuge_core`** | `packages/refuge_core` | **IN TREE (`#107`/`#108`)** | `0.1.0` -> `0.2.0` | `0.1.0` present *(needs `0.2.0` bump)* | Ready for publish (`#106` on `main`) | `demo`, `bemademo`, `golfclub`, `runclub`, `salesdemo` (`#60`), Guild schema | Bump to `0.2.0` after `#60` + `#82` client models land; publish to VPS Forgejo |
| **Forgejo Private Pub Registry** | Infra (`pub.refugesite.com`, `#15`) | **REPO/CI MERGED (`#106`)** | Infra v1 | Docs in `docs/private_pub_registry.md` + `ADR-010` | Is the registry (CI Docker proof green) | All apps once live (`refuge-powersync-demo`, `apps/bemademo`) | Safe-append `pub.refugesite.com` on VPS + publish packages |
| **`refuge_storage` / PowerSync** *(local + OE sync)* | `apps/demo/lib/src/browser_storage_*.dart` + `infra/powersync/` | **WIP** *(local posts/DMs on `main`)* | `0.1.0` | Needs extraction & `README`/`CHANGELOG` | No | `demo`, `bemademo`, Guild (`#64`), B+ `#46`/`#48` | Redeploy `demo` for `#48` B+ proof; `#64` streams queued |
| **`refuge_clubs`** *(Tee Sheet + Pace RSVP client/server)* | `server/refuge_demo_server` (`#103`) + `refuge_core` (`#82` pending) | **BACKEND MERGED (`#103`)** | `0.2.0` *(pending in `refuge_core`)* | Server tests + `.feature` on `main`; client PR next | No (path dep) | `golfclub` (`#82`), `runclub` (`#83`), `#87` honest live chip | Add `ClubApiClient` (`x-club-guest`), Caddy CORS, `#87` chip, `apps/golfclub` & `apps/runclub` |
| **`refuge_ui`** *(theme, live chip, space header, empty card)* | `packages/refuge_ui` | **0.1.0 IN TREE (`#102`)** | `0.1.0` | Yes (`README.md`, `CHANGELOG.md`) | Ready for publish (`#106` on `main`) | Workspace package; no app imports it yet | Publish `0.1.0` to live VPS Forgejo and wire into `apps/*` |
| **`refuge_marketing`** *(Offer, Pricing, Waitlist CTA Constants)* | `packages/refuge_core/lib/src/proposed_offer.dart` + JSON export (`#60`) | **WIP** *(spec `#60` ready)* | `0.2.0` | Pending `#60` PR | N/A (+ JSON for Node) | `salesdemo.refugesite.com`, `demo.refugesite.com` (`#31`) | Open & merge `#60` constants + site sync PR |
| **`refuge_spaces`** *(Templates, Builder, Discord Import, Privacy)* | `packages/refuge_core` + `server/` (`#61`–`#69`) | **PENDING** | `0.3.0` | Schema/ADR `#62` drafted in issue | No | `demo`, `bemademo`, `golfclub` Stretch, Cohort Guild | Freeze `#62` schema -> `#63` models |
| **`refuge_auth`** *(Token Mint, Roles, Firebase UID -> JWKS)* | `server/refuge_demo_server` (`#10`, `#66`, `#77`) | **PENDING** | `0.2.0` | Auth ADRs exist (`ADR-008`) | Server-side | `demo`, `bemademo`, Cohort Guild (`#77`) | Queued after `#64` sync streams |
| **`refuge_courses`** *(Course Syllabus, Progress & Reflections)* | `packages/refuge_courses` | **0.1.0 IN TREE** *(Refs `#219` `#220` `#222` `#223`)* | `0.1.0` | Yes (`README.md`, `CHANGELOG.md`) | No | Generic catalog, outline, lesson reader, progress, reflections | Open PR; live Forgejo publish stays a later operator step |
| **`refuge_mux`** *(Mux VOD Adapter + Safe Unkeyed Stub)* | `packages/refuge_mux` *(or `apps/demo` adapter -> extract)* | **PENDING** | `0.1.0` | Needs scaffold + `verify_mux_module.sh` | No | `bemademo`, Cohort Guild (`#80`), Stretch Showcase | Post-B+ Stretch stub + verifier |
| **`refuge_stream_call`** *(GetStream Realtime Audio/Video Huddle)* | `packages/refuge_stream_call` *(or adapter -> extract)* | **PENDING** | `0.1.0` | Needs scaffold + `verify_stream_module.sh` | No | `demo` (`#30`), `bemademo` (`#70`), Cohort Guild, Stretch | Post-B+ Stretch stub + verifier |
| **`refuge_testing` & Ops** *(Ratchet, Patrol, Marionette, Maestro, Uptime, Gates)* | `tool/`, `.maestro/`, `.github/workflows/`, `infra/scripts/`, `justfile` | **NEARLY DONE** | Infra v1 | `docs/firebase_test_lab.md` + CI docs | Repo tooling | All apps in monorepo + live URLs | `#86` uptime workflow remains (`#89`, `#92`, `#106`, `#110`, `#116` merged) |

---

## 3. Detailed Feature Module Breakdown (Status & Next 3 Tasks)

### A. `refuge_core` (`packages/refuge_core`) — **IN TREE** (`v0.1.0` -> `v0.2.0`)
- **What Is Built:**
  - `DemoFlavor`, `DemoPersona`, `DemoPost`, `DemoCall`, `DemoDirectMessage`, `DemoSnapshot` (`#107`, `#108`), `RefugeDemoApiClient`, and neutral offline `fallbackSnapshot`.
  - Unit tests and LCOV coverage ratchet (`>= 85.00%` baseline).
- **What Is Remaining for `0.2.0` + Publish:** Publish initial `0.1.0` via live Forgejo (`#106` CLI already sets `publish_to` on staged tarballs), and bump `0.2.0` once `#60`/`#82` client models land (`#63` also replaces/deprecates hard-coded `DemoFlavor`).
- **Next 3 Tasks:**
  1. Run live `#47`/`#48` browser check after `apps/demo` is redeployed to VPS (`#107` and `#108` are already on `main`).
  2. Add `ClubSlot`/`ClubSignup`/`ClubApiClient` with `x-club-guest` support (`#82`) and `proposed_offer.dart` (`#60`).
  3. Update `packages/refuge_core/README.md`, `CHANGELOG.md`, and SemVer `0.2.0` metadata and publish to `pub.refugesite.com`.

### B. `pub.refugesite.com` Forgejo 15 LTS Private Pub Registry (`#15`) — **REPO & CI MERGED (`#106`)**
- **Purpose:** Single source of truth for versioned Forge packages consumed cleanly by `neiljaywarner/refuge-powersync-demo`, `apps/bemademo`, `apps/golfclub`, `apps/runclub`, and external partner repositories.
- **Merged on `main` (`#106` / `46c8d83`, `Closes #15`):** `infra/compose.yaml` (`forgejo:15` LTS service), `infra/Caddyfile` (`pub.refugesite.com`), `tool/forgejo_pub_cli.dart`, `tool/forgejo_pub_support.dart`, `test/forgejo_pub_cli_test.dart`, `.sh` wrappers, `docs/private_pub_registry.md`, and CI `forgejo-pub-proof` job.
- **Next 3 Tasks:**
  1. Do not add the Forgejo service or `infra/scripts/verify_forgejo_pub.sh`. The service is already in `infra/compose.yaml`, and CI already runs that script (`forgejo-pub-proof`). Remaining work is the live host: back up the Caddy config and append only the existing `pub.refugesite.com` block, then start the service that is already in `infra/compose.yaml` (`docs/private_pub_registry.md`).
  2. After that deploy, confirm `https://demo.refugesite.com/` and `/sync/stream` still answer, then create the registry admin user only if it is missing. Mint tokens in the environment. Do not commit or print them.
  3. Publish `refuge_core` and `refuge_ui 0.1.0` with the existing `infra/scripts/publish_packages_to_forgejo.sh`. Downstream consumers read `FORGEJO_PUB_TOKEN` from the environment.

### C. `refuge_storage` / Persistence & PowerSync (`#35`, `#46`, `#48`, `#64`, `#73`) — **WIP**
- **What Is Built:**
  - Visitor browser-local persistence (`DemoLocalStore` over `window.localStorage` / in-memory fallback) for posts (`#46`) and direct messages (`#108` on `main`).
  - Self-hosted PowerSync Open Edition verified on VPS Postgres 16 with `maker_messages` round-trip proof (`#35`) and 1 GB WAL slot cap.
  - R2 off-box Postgres backup + scratch restore scripts (`#73` merged; R2 provisioning and live off-box proof remain separate).
- **Next 3 Tasks:**
  1. Redeploy `apps/demo` and verify the `#108` direct-message store on desktop and mobile.
  2. Pin the PowerSync Docker image (`#45`); verify R2 backups when bucket credentials are provisioned, using merged `#73` tooling.
  3. Implement multi-table `tenant_config`, `spaces`, and `posts` PowerSync sync streams (`#64`).

### D. `refuge_clubs` — Shared Club Slots & Live Status (`#82`, `#83`, `#87`) — **BACKEND MERGED (`#103`)**
- **Supported Demos:** Golf (`Cedar Hollow`), Running (`Lakeside`), plus future pickup games / potlucks.
- **Merged on `main` (`#103` / `9cf76b0`):** Transactional `/api/v1/clubs/{club}/slots` endpoints, `x-club-guest` guest-ID isolation + `cache-control: private, no-store`, `config.flavor == 'demo'` guard, Cedar Hollow + Lakeside seeds, `.feature` + 8 DB/HTTP tests, and `postgres-and-http` CI workflow. Superseded oversized PRs `#90` and `#93` are closed with branches preserved for extraction.
- **Next 3 Tasks:**
  1. Add `ClubSlot`/`ClubSignup`/`ClubApiClient` (`x-club-guest` header) to `packages/refuge_core` and Caddy `/api/v1/clubs/*` CORS (`#82`).
  2. Build shared `LiveConnectionChip` (`Live: shared with everyone` vs `Can't reach the server, retrying` + cached timestamp) (`#87`).
  3. Port `apps/golfclub` (`#82`) and `apps/runclub` (`#83`) cleanly onto the `#103` backend and `#87` chip.

### E. `refuge_ui` — Shared theme and chrome (`#15`, `#65`, `#87`) — **0.1.0 IN TREE (`#102`)**
- **Already in the tree:** `packages/refuge_ui` `0.1.0` (`#102` / `730231c`) is a workspace member. Widgets: `SensoryMode`, `MonasticChrome`, `SensoryThemeData`, `SyncHealthState`, `LiveSyncStatusChip`, `SanctuarySpaceHeader`, and `EmptyStateCard`. `README.md` and `CHANGELOG.md` are present. Widget tests cover the themes, the sync chip, and a 360px header and empty card.
- **What remains:**
  1. No app imports the package yet.
  2. Live publish of `0.1.0` waits on safe-appending Forgejo (`#15` / `#106`) on the VPS.
  3. Contrast, 44 px targets, and `Semantics` on the apps that will consume it (`#33`) are still open.

### F. `refuge_marketing` — Pricing, Waitlist & Cross-Site Offer Constants (`#60`, `#31`) — **WIP**
- **Supported Demos:** `salesdemo.refugesite.com` (Node static build) and `demo.refugesite.com` footer/hero CTA.
- **Condition:** Queued behind live B+ deployment verification (`#47`/`#48`).
- **Next 3 Tasks:**
  1. Add `proposed_offer.dart` + exported JSON fixture in `packages/refuge_core` (`$49/mo`, proposed disclaimer, `Coming soon` snackbar string).
  2. Consume the exported constants in `refuge-salesdemo/build.mjs` & `contact/lib/main.dart`, fixing `/pricing/`, `/waitlist`, `/contact/`, and `/roadmap/`.
  3. Surface the matching `$49/mo` proposed card + snackbar cleanly in `apps/demo` without cluttering first-paint Northstar spaces.

### G. `refuge_spaces` — Multi-Tenant Templates & Discord-Style Builder (`#61`–`#69`) — **PENDING**
- **Supported Demos:** `demo`, `bemademo`, Cohort Guild, Stretch Golf community.
- **Condition:** Multi-day track (`#62`/`#63` schema & pure-Dart models first, then `#67`/`#69` UI & Discord paste parser).
- **Next 3 Tasks:**
  1. Finalize `ADR-011` and `packages/refuge_core/schema/tenant_template.schema.json` (`#62`).
  2. Ship pure Dart `TenantConfig`, `Space`, `SpaceCategory`, `TenantTemplate.fromJson`, and CI "no other tenant strings" guard (`#63`, `#65`).
  3. Build pure Dart Discord channel-list paste parser (`#69` v1) and templates gallery UI (`#67`).

### H. `refuge_auth` — Token Mint, Roles & Firebase UID Exchange (`#10`, `#66`, `#77`) — **PENDING**
- **Supported Demos:** Authenticated tier for `demo`, `bemademo`, and Cohort Guild.
- **Condition:** Queued after `#64` sync streams exist.
- **Next 3 Tasks:**
  1. Implement Serverpod `/api/v1/token` endpoint issuing short-lived asymmetric JWKS JWTs for PowerSync (`#10`, `#77`).
  2. Enforce `owner/admin/moderator/member` matrix + `user_created_spaces` flag checks inside Serverpod upload endpoints (`#66`).
  3. Support role label aliases (`educator`/`facilitator`/`learner`) in tenant pack config (`#79`) without forking core permissions.

### I. `refuge_courses` (`#76`, `#80`, `#81`) — **IMPLEMENTED (`0.1.0` MVP)**
- **What Works Today:** Tenant-neutral models, `CourseRepository`, in-memory progress and reflections, catalog, outline, and lesson reader. Lesson video reuses `refuge_course_video`.
- **Next 3 Tasks:**
  1. Durable storage adapters for progress and reflections.
  2. `#76` sharing rules for a published catalog.
  3. Keep the package tenant-neutral in sample data, tests, and docs.

### I2. `refuge_mux` (`#80`) & `refuge_stream_call` (`#10`, `#30`, `#70`) — **PENDING (Post-B+ Stretch Gate)**
- **Credential Status on VPS (checked safely without printing `.env`):** `DEMO_STREAM_API_KEY` is currently empty and zero `MUX_*` keys are configured (`DO NOT purchase accounts`).
- **Condition:** Locked until Northstar B+ (`#47`/`#48`) is redeployed and passes live browser verification.
- **Next 3 Tasks (Per Module):**
  1. **`refuge_mux`:** Build `MuxPlaybackConfig` + env adapter checking `MUX_TOKEN_ID` / `playbackId`, interactive captioned player fallback stub when keys are absent, and `infra/scripts/verify_mux_module.sh`.
  2. **`refuge_stream_call`:** Build `CallStageConfig` + Serverpod token mint hook + env adapter checking `DEMO_STREAM_API_KEY`, interactive huddle room (join/leave, mute toggle, active speaker + watch-together tile) when unkeyed, and `infra/scripts/verify_stream_module.sh`.
  3. Keep both modules unkeyed until the stretch gate opens.

### J. `refuge_testing` & Release Quality (`tool/`, `.maestro/`, `integration_test/`, `justfile`) — **NEARLY DONE**
- **What Works Today:**
  - LCOV coverage ratchet (`>= 85.00%`), `dart analyze --fatal-infos`, split `just format`/`analyze`/`test`/`status` gates (`#110`), GitHub CI workflows (`ci.yml` 5 jobs including `forgejo-pub-proof` + `club-slots.yml` `postgres-and-http`), Patrol `4.10.0` journeys (`#92`), Marionette `0.7.0` live web inspector, and Maestro headless chromium/mobile E2E flows.
- **Remaining baseline item:** `#86` uptime workflow (`#89` and `#92` are merged).
- **Next 3 Tasks:**
  1. Validate a configured Firebase Test Lab run with the `aapt2` fix from merged `#89`.
  2. Expand `.maestro/` web + Pixel 9a suite (`#26`) covering `#47`, `#48`, `salesdemo` (`#60`), and clubs (`#82`/`#83`).
  3. Ship `.github/workflows/uptime.yml` (`#86`) polling all 6 demo URLs every 15 minutes.
