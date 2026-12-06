# Refuge Packages & Feature Modules Status (`refuge_packages_status.md`)

> **Cross-Linked Hub:** [Saturday PM Plan & Status (`28nov_pm_plan_and_status.md`)](./28nov_pm_plan_and_status.md) · [All Demo Grades (`demo_readiness_all_demo_grades.md`)](./demo_readiness_all_demo_grades.md) · [Sprint Tracker (`status.md`)](./status.md) · [Live Handoff (`28nov_1218am_status_and_progress.md`)](./28nov_1218am_status_and_progress.md) · [README](./README.md) · [Wiki Home](./docs/wiki/Home.md)
>
> **Last Updated:** `2026-11-28 16:40 CT` (`America/Chicago`) · **Registry ADR:** `ADR-010` (`#15` Forgejo 15 LTS `pub.refugesite.com`)

---

## 1. Publishing Philosophy & Registry Reality

- **Target Distribution (`#15`, `ADR-010`):** Shared Refuge Dart/Flutter modules should publish to our self-hosted **Forgejo 15 LTS private `pub.dev` registry** at `https://pub.refugesite.com` with strict **SemVer** (`MAJOR.MINOR.PATCH`), a clean `CHANGELOG.md`, a runnable `README.md`, and passing CI + coverage ratchet (`>= 85%`).
- **Today's Honest Bridge:** `pub.refugesite.com` (`#15`) is **not standing yet** (waiting on `pub` DNS `A` record, compose setup, and registry token provisioning). Until `#15` is live, workspace apps (`apps/demo`, upcoming `apps/golfclub`, `apps/runclub`) consume shared packages via **Dart Pub Workspace path dependencies** (`packages/*`), while keeping package APIs decoupled and Forgejo-publishable without breaking callers.
- **Core Boundary Rule:** `packages/refuge_core` stays strictly **tenant-neutral and pure Dart** — zero faith/church/club-specific hardcoded strings, zero Mux SDK imports, and zero Firebase UI lock-in. Domain packs and optional adapters live in dedicated packages (`refuge_mux`, `refuge_stream_call`, `refuge_courses`, `tenants/<slug>/template.json`).

---

## 2. Portfolio Module Matrix

| Module / Package | Package Path (or Planned) | State | Current -> Target SemVer | `CHANGELOG` & `README` Ready? | Forgejo Published? | Demos Supported | ETA |
| :--- | :--- | :---: | :---: | :---: | :---: | :--- | :--- |
| **`refuge_core`** | `packages/refuge_core` | **NEARLY DONE** | `0.1.0` -> `0.2.0` | `0.1.0` present *(needs `0.2.0` bump)* | No (`#15` pending; path dep active) | `demo`, `bemademo`, `golfclub`, `runclub`, `salesdemo` (`#60`), Guild schema | Today (`0.2.0` after `#48` + `#60` + `#82`) |
| **Forgejo Private Pub Registry** | Infra (`pub.refugesite.com`, `#15`) | **PENDING** | Infra v1 | Docs in `docs/wiki/ADRs.md` (`ADR-010`) | Is the registry | All apps once live (`apps/bemademo`, partner apps) | Post-B+ (`~3–4 hrs` after DNS) |
| **`refuge_storage` / PowerSync** *(local + OE sync)* | `apps/demo/lib/src/browser_storage_*.dart` + `infra/powersync/` | **WIP** *(B offline done; sync streams next)* | `0.1.0` | Needs extraction & `README`/`CHANGELOG` | No | `demo`, `bemademo`, Guild (`#64`), B+ `#46`/`#48` | Local store **DONE**; `#64` streams next week |
| **`refuge_clubs`** *(Tee Sheet + Pace RSVP client/server)* | Inside `refuge_core` + `server/refuge_demo_server` (`#82`) | **WIP** *(spec `#82`/`#83` active)* | `0.2.0` *(in `refuge_core`)* | Pending `#82` PR | No (path dep) | `golfclub` (`#82`), `runclub` (`#83`), `#87` honest live chip | Tonight (`#82` target 7 PM CT) |
| **`refuge_ui`** *(Theme, Banner, Live Chip, Navigation Chrome)* | `packages/refuge_ui` *(planned in `#15` / `#87`)* | **PENDING** | `0.1.0` | Needs package scaffold | No | `demo`, `bemademo`, `golfclub`, `runclub` | Sprint +1 (`~1–2 hrs` once extracted) |
| **`refuge_marketing`** *(Offer, Pricing, Waitlist CTA Constants)* | `packages/refuge_core/lib/src/proposed_offer.dart` + JSON export (`#60`) | **WIP** *(spec `#60` ready)* | `0.2.0` | Pending `#60` PR | N/A (+ JSON for Node) | `salesdemo.refugesite.com`, `demo.refugesite.com` (`#31`) | Today (`#60`) |
| **`refuge_spaces`** *(Templates, Builder, Discord Import, Privacy)* | `packages/refuge_core` + `server/` (`#61`–`#69`) | **PENDING** | `0.3.0` | Schema/ADR `#62` drafted in issue | No | `demo`, `bemademo`, `golfclub` Stretch, Cohort Guild | Phased (`#62`–`#69`) |
| **`refuge_auth`** *(Token Mint, Roles, Firebase UID -> JWKS)* | `server/refuge_demo_server` (`#10`, `#66`, `#77`) | **PENDING** | `0.2.0` | Auth ADRs exist (`ADR-008`) | Server-side | `demo`, `bemademo`, Cohort Guild (`#77`) | Sprint +2 |
| **`refuge_courses`** *(Course Syllabus, Progress & Reflections)* | `packages/refuge_courses` *(Post-B+ Stretch)* | **PENDING** | `0.1.0` | Needs scaffold | No | Cohort Guild (`#76`, `#80`, `#81`), Stretch Course Showcase | Today Post-B+ (`~30m` stub module) |
| **`refuge_mux`** *(Mux VOD Adapter + Safe Unkeyed Stub)* | `packages/refuge_mux` *(or `apps/demo` adapter -> extract)* | **PENDING** | `0.1.0` | Needs scaffold + `verify_mux_module.sh` | No | `bemademo`, Cohort Guild (`#80`), Stretch Showcase | Today Post-B+ (`~30m` stub + verifier) |
| **`refuge_stream_call`** *(GetStream Realtime Audio/Video Huddle)* | `packages/refuge_stream_call` *(or adapter -> extract)* | **PENDING** | `0.1.0` | Needs scaffold + `verify_stream_module.sh` | No | `demo` (`#30`), `bemademo` (`#70`), Cohort Guild, Stretch | Today Post-B+ (`~30m` stub + verifier) |
| **`refuge_testing` & Ops** *(Ratchet, Patrol, Marionette, Maestro, Uptime)* | `tool/`, `.maestro/`, `.github/workflows/`, `infra/scripts/` | **NEARLY DONE** | Infra v1 | `docs/firebase_test_lab.md` + CI docs | Repo tooling | All apps in monorepo + live URLs | Nearly complete (`#86` remains; #89 merged) |

---

## 3. Detailed Feature Module Breakdown (Status, ETA & Next 3 Tasks)

### A. `refuge_core` (`packages/refuge_core`) — **NEARLY DONE** (`v0.1.0` -> `v0.2.0`)
- **What Is Built Today:**
  - `DemoFlavor`, `DemoPersona`, `DemoPost`, `DemoCall`, `DemoSnapshot` (`prependPost`), `RefugeDemoApiClient`, and neutral offline `fallbackSnapshot`.
  - Unit tests (`7/7` passing) and LCOV coverage ratchet (`97.44%` vs `85.00%` baseline).
- **What Is Missing for Forgejo Readiness:** `0.1.0` `README.md` & `CHANGELOG.md` exist in `packages/refuge_core/` and need `0.2.0` updates once `#47`/`#48`/`#60`/`#82` models land (`#63` also replaces/deprecates hard-coded `DemoFlavor`).
- **ETA:** Core `0.2.0` models complete today; Forgejo publish upon `#15`.
- **Next 3 Tasks:**
  1. `#47` and `#48` are on main as #107 and #108. Do not rebuild them here. The live check is still open because the demo has not been redeployed.
  2. Add `ClubSlot`/`ClubSignup`/`ClubApiClient` (`#82`) and `proposed_offer.dart` (`#60`).
  3. Update `packages/refuge_core/README.md`, `CHANGELOG.md`, and SemVer `0.2.0` metadata ready for `pub.refugesite.com`.

### B. `pub.refugesite.com` Forgejo 15 LTS Private Pub Registry (`#15`) — **PENDING**
- **Purpose:** Single source of truth for versioned Forge packages consumed cleanly by `apps/bemademo`, `apps/golfclub`, `apps/runclub`, and external partner repositories.
- **ETA:** ~3–4 hours once `pub` DNS `A` record is verified and post-B+ priority shifts to infra.
- **Next 3 Tasks:**
  1. Verify the `pub.refugesite.com` record. If it is missing, request it from the owner. Do not edit DNS. Then confirm the Caddy reverse-proxy block.
  2. Add Forgejo 15 LTS container in `infra/compose.yml` + `verify_forgejo_pub.sh` CI proof.
  3. Publish `refuge_core 0.2.0` & `refuge_ui 0.1.0` with signed token instructions in `docs/ops.md`.

### C. `refuge_storage` / Persistence & PowerSync (`#35`, `#46`, `#48`, `#64`, `#73`) — **WIP**
- **What Is Built Today:**
  - Visitor browser-local persistence (`DemoLocalStore` over `window.localStorage` / in-memory fallback) for posts (`#46`).
  - Self-hosted PowerSync Open Edition verified on VPS Postgres 16 with `maker_messages` round-trip proof (`#35`) and 1 GB WAL slot cap.
  - R2 off-box Postgres backup + scratch restore scripts (#73 merged; R2 provisioning and live off-box proof not verified here).
- **ETA:** `#48` is on main as #108. The live check waits on a demo redeploy. Multi-table Postgres + PowerSync sync streams (`#64`) are **next sprint**.
- **Next 3 Tasks:**
  1. Leave the #108 direct-message store in place. The live B+ check is still open because the demo has not been redeployed.
  2. Pin the PowerSync Docker image (`#45`); verify R2 backups when provisioned, using the merged #73 tooling.
  3. Implement multi-table `tenant_config`, `spaces`, and `posts` PowerSync sync streams (`#64`).

### D. `refuge_clubs` — Shared Club Slots & Live Status (`#82`, `#83`, `#87`) — **WIP**
- **Supported Demos:** Golf (`Cedar Hollow`), Running (`Lakeside`), plus future pickup games / potlucks.
- **ETA:** Backend + Golf tonight (`#82`); honest status chip (`#87`) + Running Club (`#83`) right after `#82` lands on VPS.
- **Next 3 Tasks:**
  1. Ship Serverpod transactional `/api/v1/clubs/{club}/slots` + `ClubApiClient` (`#82`) with `409 {error: "full"}` lock test.
  2. Build shared `LiveConnectionChip` (`Live: shared with everyone` vs `Can't reach the server, retrying` + cached timestamp) (`#87`).
  3. Port Running Club (`apps/runclub`) onto the same client/endpoints with `capacity = NULL` (`#83`).

### E. `refuge_ui` — Shared Theme, Banner & Chrome (`#15`, `#65`, `#87`) — **PENDING**
- **Purpose:** Eliminate duplicated `DemoBanner`, space headers, empty/offline cards, and theme builders across `apps/demo`, `apps/bemademo`, `apps/golfclub`, `apps/runclub`.
- **ETA:** ~1–2 hours after `#48` and `#82` stabilize widget patterns.
- **Next 3 Tasks:**
  1. Extract `DemoBanner`, `LiveStatusChip`, and data-driven `TenantTheme` from `apps/demo` & `apps/golfclub` into `packages/refuge_ui`.
  2. Enforce accessibility contrast, 44 px+ tap targets, and `Semantics` labels across narrow `390x844` phone viewports (`#33`).
  3. Add golden/widget test suite, `README.md`, `CHANGELOG.md`, and `0.1.0` pubspec.

### F. `refuge_marketing` — Pricing, Waitlist & Cross-Site Offer Constants (`#60`, `#31`) — **WIP**
- **Supported Demos:** `salesdemo.refugesite.com` (Node static build) and `demo.refugesite.com` footer/hero CTA.
- **ETA:** Today (`#60`).
- **Next 3 Tasks:**
  1. Add `proposed_offer.dart` + exported JSON fixture in `packages/refuge_core` (`$49/mo`, proposed disclaimer, `Coming soon` snackbar string).
  2. Consume the exported constants in `refuge-salesdemo/build.mjs` & `contact/lib/main.dart`, fixing `/pricing/`, `/waitlist`, `/contact/`, and `/roadmap/`.
  3. Surface the matching `$49/mo` proposed card + snackbar cleanly in `apps/demo` without cluttering first-paint Northstar spaces.

### G. `refuge_spaces` — Multi-Tenant Templates & Discord-Style Builder (`#61`–`#69`) — **PENDING**
- **Supported Demos:** `demo`, `bemademo`, Cohort Guild, Stretch Golf community.
- **ETA:** Phase 0/1 (`#62`, `#63`) ~4–6 hours; full builder + Discord paste import (`#67`, `#69`) multi-day sprint.
- **Next 3 Tasks:**
  1. Finalize `ADR-011` and `packages/refuge_core/schema/tenant_template.schema.json` (`#62`).
  2. Ship pure Dart `TenantConfig`, `Space`, `SpaceCategory`, `TenantTemplate.fromJson`, and CI "no other tenant strings" guard (`#63`, `#65`).
  3. Build pure Dart Discord channel-list paste parser (`#69` v1) and templates gallery UI (`#67`).

### H. `refuge_auth` — Token Mint, Roles & Firebase UID Exchange (`#10`, `#66`, `#77`) — **PENDING**
- **Supported Demos:** Authenticated tier for `demo`, `bemademo`, and Cohort Guild.
- **ETA:** ~4–6 hours after `#64` streams exist.
- **Next 3 Tasks:**
  1. Implement Serverpod `/api/v1/token` endpoint issuing short-lived asymmetric JWKS JWTs for PowerSync (`#10`, `#77`).
  2. Enforce `owner/admin/moderator/member` matrix + `user_created_spaces` flag checks inside Serverpod upload endpoints (`#66`).
  3. Support role label aliases (`educator`/`facilitator`/`learner`) in tenant pack config (`#79`) without forking core permissions.

### I. `refuge_courses` (`#76`, `#80`, `#81`), `refuge_mux` (`#80`), & `refuge_stream_call` (`#10`, `#30`, `#70`) — **PENDING (Stub-Ready Post-B+ Stretch)**
- **Credential Status on VPS (checked safely without printing `.env`):** `DEMO_STREAM_API_KEY` is currently empty and zero `MUX_*` keys are configured (`DO NOT purchase accounts`).
- **ETA:** Interactive module vertical slices + shell verifier scripts **today after B+ passes live Maestro verification**.
- **Next 3 Tasks (Per Module):**
  1. **`refuge_courses`:** Define neutral `CourseModule`, `LessonItem`, progress persistence (`DemoLocalStore` / later DB), and `author_only` reflection model (`#76`) kept out of analytics.
  2. **`refuge_mux`:** Build `MuxPlaybackConfig` + env adapter checking `MUX_TOKEN_ID` / `playbackId`, interactive captioned player fallback stub when keys are absent, and `infra/scripts/verify_mux_module.sh`.
  3. **`refuge_stream_call`:** Build `CallStageConfig` + Serverpod token mint hook + env adapter checking `DEMO_STREAM_API_KEY`, interactive huddle room (join/leave, mute toggle, active speaker + watch-together tile) when unkeyed, and `infra/scripts/verify_stream_module.sh`.

### J. `refuge_testing` & Release Quality (`tool/`, `.maestro/`, `integration_test/`) — **NEARLY DONE**
- **What Works Today:**
  - LCOV coverage ratchet (`97.44% >= 85.00%`), `dart analyze --fatal-infos`, 4 GitHub CI jobs (`infra-validate`, `server-and-isolation`, `packages-and-ratchet`, `powersync-proof`), Patrol `4.10.0` Android harness, Marionette `0.7.0` live web inspector, and Maestro headless chromium/mobile E2E flows.
- **Remaining baseline item:** `#86` uptime workflow; PR #89 is merged.
- **Next 3 Tasks:**
  1. Validate a configured Firebase Test Lab run with the `aapt2` fix from merged PR #89.
  2. Expand `.maestro/` web + Pixel 9a suite (`#26`) covering `#47`, `#48`, `salesdemo` (`#60`), and clubs (`#82`/`#83`).
  3. Ship `.github/workflows/uptime.yml` (`#86`) polling all 6 demo URLs every 15 minutes.
