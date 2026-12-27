# All Refuge Demos — Marketing & Technical Readiness Grades (`demo_readiness_all_demo_grades.md`)

> **Cross-Linked Hub:** [3 Dec Status (`3dec_status.md`)](./3dec_status.md) · [Saturday PM Plan & Status (`28nov_pm_plan_and_status.md`)](./28nov_pm_plan_and_status.md) · [Packages & Modules Status (`refuge_packages_status.md`)](./refuge_packages_status.md) · [Sprint Tracker (`status.md`)](./status.md) · [Live Handoff (`28nov_1218am_status_and_progress.md`)](./28nov_1218am_status_and_progress.md) · [README](./README.md) · [Wiki Home](./docs/wiki/Home.md) · [Ops Runbook](./docs/ops.md)
>
> **Last Updated:** `2026-12-27 00:45 CT` (`America/Chicago`) · **Scope:** Public-safe readiness scorecard across all active Refuge demos & partner tracks (`#114` merged `3233ea8b`; `#112a` CI cross-tenant isolation via `POST /api/v1/sync/batch` + `powersync_storage`/`powersync_role` checks). Music Clubs wiki notes are on `#259`, merged with `main` at `39dd0b1`. The live sales site and `demo.refugesite.com` have not been redeployed.

---

## Grading Scale

| Grade | Meaning for a Live Partner / Investor Call |
| :---: | :--- |
| **F / D** | Placeholder HTML, down host, broken TLS, or dead screen. Cannot demo. |
| **C- / C** | Valid HTTPS shell with static sample data (`Show & Tell` + one post), but reloads wipe visitor actions or key flows look empty. |
| **C+** | Working single-device prototype with partial persistence or honest copy, missing multi-entity polish or live proof. |
| **B** | Visitor can write real content that survives a page reload, UI renders cleanly (icons + layout), proven by automated tests + Playwright/Maestro live screenshots. |
| **B+** *(Core Community)* | **15-minute friendly-demo ready:** multiple spaces, seeded community cast, reload-persistent posting + direct messages, zero obvious dead controls, Maestro-verified desktop & mobile. *(Single-screen club verticals use **Club Vertical B+**: shared persistent Postgres backend, live/offline status chip, and dual-browser race proof.)* |
| **A-** | Multi-browser/multi-user live shared backend (Postgres + PowerSync / Serverpod), trimmed public `/status`, scheduled uptime checks, automated backups, aligned pricing/waitlist messaging. |
| **A** | Production pilot ready: full auth/roles (`member_roles`), private spaces + `author_only` privacy, Forgejo private package publishing (`pub.refugesite.com`), media/realtime calls working live. |

---

## 1. Master Readiness Scorecard

| Demo / Track | Purpose | Live URL(s) | Source Repo / Runtime | Current Grade | Next Milestone Grade | Next Condition / Gate | Primary Blockers / Issues |
| :--- | :--- | :--- | :--- | :---: | :---: | :--- | :--- |
| **1. Refuge Core Demo** *(Northstar Maker Collective)* | Business partner **"sell from"** live community platform demo | [`https://demo.refugesite.com`](https://demo.refugesite.com) | `neiljaywarner/refuge-demo` (`apps/demo` + Serverpod + PG 16 + PowerSync) | **B** | **B+** | After demo redeploy + browser check | `#107` and `#108` are on `main`; live **B+** waits on VPS static redeploy and check |
| **2. Refuge Sales & Marketing Site** | Business partner **"sell with"** pitch, pricing & roadmap site | [`https://salesdemo.refugesite.com`](https://salesdemo.refugesite.com) | `neiljaywarner/refuge-salesdemo` (Node static + Jaspr + Caddy) | **C+ / B-** | **B+** | After `#60` PR + site deploy | `#60`: replace `Pricing TBD` with proposed `$49/mo`, `Coming soon` snackbar, fix `/waitlist` 404, move DMs/events from `Now` to `Soon` |
| **3. BEMA Study Group Demo** | Faith/study-group showcase on shared forge architecture | [`https://bemademo.refugesite.com`](https://bemademo.refugesite.com) *(temporary fallback from `refuge` PR `#997`; public URL not tracked here)* | `refuge-demo` (`bema_demo` DB + `bema-demo-server` + `POST /api/v1/sync/batch` `#112a`) | **D** *(VPS)* / **C** *(fallback)* | **B** *(on Forge)* | Pending `#112b` toggle + `#65`, `#70` | Placeholder HTML on VPS; `#112a` proves `bema_demo`/`powersync_storage` isolation in CI; awaits `#112b` 3-layer toggle, PowerSync web WASM, & logo `#7` |
| **4. Golf Club Demo** *(Cedar Hollow Golf Club)* | Interactive league tee-sheet club vertical + Stretch multi-space demo | [`https://refuge-golfclub-demo.web.app`](https://refuge-golfclub-demo.web.app) | `neiljaywarner/refuge-club-demos` (`golfclub/` -> moving to `apps/golfclub`) | **C-** | **Club Vertical B+** | After `#82` client/CORS/chip + VPS/Firebase deploy *(Stretch post-core B+)* | Backend `#103` is on `main` (`x-club-guest` + `demo` guard); client UI still hardcoded until `ClubApiClient` + CORS + `apps/golfclub` (`#82`) + `#87` chip land |
| **5. Running Club Demo** *(Lakeside Run Club)* | Pace-group RSVPs club vertical sharing club backend | [`https://refuge-runclub-demo.web.app`](https://refuge-runclub-demo.web.app) | `neiljaywarner/refuge-club-demos` (`runclub/` -> moving to `apps/runclub`) | **C-** | **Club Vertical B+** | After `#82` client/CORS + `#83` app + Hosting deploy | Lakeside seeds/backend `#103` on `main`; client still hardcoded until `ClubApiClient` + CORS + `apps/runclub` (`#83`) + `#87` chip land |
| **6. Cohort & Course Guild Track** *(Guild Schema & Modules)* | Multi-tenant course + cohort + video + reflection community | *(Private client repo; public forge contract in `#61`–`#81`)* | Private app repo + shared forge contract (`#62`, `#76`–`#81`) | **Unscored** *(Schema C+)* | **A** Architecture Locked | Pending `#62`, `#76`–`#81` | Requires ADR-011 PowerSync decision (`#78`), Firebase UID -> JWKS (`#77`), `author_only` privacy (`#76`), opaque `mux_playback_id` (`#80`), pack `#81` |

---

## 2. Refuge Core Platform Demo (`demo.refugesite.com`) — **"Sell From" Product Demo**

- **Live URL:** `https://demo.refugesite.com` (Caddy TLS 200, static Flutter release web shell + Serverpod 4 `/status` & `/api/v1/snapshot` + Postgres 16 + PowerSync Open Edition).
- **Current Grade: B** *(upgraded from C on 2026-11-28 via PR `#84` / commit `67ce03a`, closing `#46`)*.
- **What Works Today (Verified):**
  - First-paint neutral community (`Northstar Maker Collective`) renders banner, composer (`Share a note in Show & Tell`), seeded space `Show & Tell`, seeded post (`Quiet workspace setup for weekend electronics projects`), and Saturday gathering card without any loading delay.
  - Material icons (`uses-material-design: true`) and web accessibility tree (`SemanticsBinding.instance.ensureSemantics()`) render cleanly on both desktop (`1280x900`) and mobile (`390x844`).
  - Tap-to-open detail screens for posts and gatherings (`#74`).
  - Visitor-authored posts persist across browser reloads via `DemoLocalStore` (`window.localStorage`) and are verified by Maestro screenshots on the live host.
- **How to Raise Grade:**
  - **B -> B+:**
    1. **Merged in git:** `#107` (`#47`, Workshop Notes and three seeded members) and `#108` (`#48`, a direct message that survives reload) are on `main`.
    2. **Still outstanding:** redeploy the demo and check it on desktop and mobile. This docs change does not deploy, so the live grade stays **B**.
  - **B+ -> A-:**
    1. **`#60` / `#31`:** Surface aligned `$49/mo` proposed pricing & `Coming soon` pilot button without cluttering the feed.
    2. **`#85`:** Trim `database` & `dbUser` from public `/status` JSON while preserving DB health probe.
    3. **`#86` & `#73`:** Enable 15-minute GitHub Actions uptime check (`uptime.yml`) and wire Cloudflare R2 bucket keys for nightly Postgres backups (`PR #73` tooling merged as `af10a21`).
    4. **`#64`:** Replace browser-only `DemoLocalStore` write path with live Postgres + self-hosted PowerSync sync across two separate browser contexts.
  - **A- -> A:**
    1. **`#65`–`#69`:** Data-driven tenant packs, Discord channel-list paste importer, role/permission enforcement (`member_roles`), private spaces, and live Stream call token minting (`#10`, `#30`).

---

## 3. Refuge Sales & Marketing Site (`salesdemo.refugesite.com`) — **"Sell With" Presentation Site**

- **Live URL:** `https://salesdemo.refugesite.com` (`Caddyfile` vhost committed in `#75`, served statically from `neiljaywarner/refuge-salesdemo` `public/`).
- **Current Grade: C+ / B-** *(Live over HTTPS with 10 clean pages and `noindex`, but has 3 approved honesty fixes queued in `#60`)*.
- **What Works Today:**
  - Fast static site generated by `build.mjs` + compiled Jaspr contact island (`contact.js`), covering overview, product highlights, pricing, roadmap (`Now / Soon / Planned`), and contact.
  - Caddy vhost configuration tracked in `infra/Caddyfile` (`PR #75`).
- **How to Raise Grade:**
  - **C+ -> B+ (Tracked in `#60`):**
    1. Replace **"Pricing TBD"** on `/pricing/` with **$49/mo (proposed)** for ministries and communities plus the explicit nothing-is-for-sale / may-change disclaimer (sourced from shared `packages/refuge_core` offer constants).
    2. Unify `/contact/`, `/waitlist`, `/waitlist/` (currently 404), and every **Join the waitlist** button onto an explicit **Coming soon** state displaying the exact snackbar: `Contact is coming soon. Thanks for your interest!` (zero fake form submission, zero public personal email).
    3. Audit `/roadmap/` **Now** column: keep spaces & feed in **Now**, move **direct messages** and **events** to **Soon** until `#48` / events actually ship live.
  - **B+ -> A-:**
    1. Wire real waitlist/pilot intake backend (`refuge-salesdemo #2`) with spam protection and private storage.
    2. Add `.maestro/salesdemo_web_honesty.yaml` + `#86` uptime monitoring.

---

## 4. BEMA Study Group Demo (`bemademo.refugesite.com`)

- **Live URLs:**
  - VPS Forge host: `https://bemademo.refugesite.com` — **Grade D** (currently serves fallback HTML placeholder waiting for Forge tenant build).
  - Fallback build (`refuge` PR `#997`): temporary study-group walkthrough on a separate hosting stack (public fallback URL is not tracked in this repo) — **Grade C**.
- **What Exists on the Forge Today:**
  - Isolated `bema_demo` PostgreSQL 16 database + role and running `bema-demo-server` container (`PR #17`, `#2`).
  - TLS certificate + Caddy routing verified live (`HTTP/2 200`).
- **How to Raise Grade:**
  - **D -> B (`#6`, `#7`, `#8`, `#70`):**
    1. Land schema & core models (`#62`, `#63`), Postgres provisioning (`#64`), and data-driven `apps/demo` shell (`#65`).
    2. Add neutral-separated `tenants/bemademo/template.json` pack (Weekly Study, Prayer, Videos/Resources, seeded episode data, BEMA dark/red palette `#7`, wordmark text only until logo permission arrives).
    3. Verify Flutter Web PowerSync worker + `.wasm` assets (`#70` hosting choice A on Caddy same-origin strongly preferred over cross-origin `.web.app` hosting).
  - **B -> A-:**
    1. Wire `#10` invite/persona token endpoint + live Stream study huddle check + nightly pack reset (`#9`) + CI "no cross-tenant string leakage" guard (`#65`).

---

## 5. Golf Club Demo (`refuge-golfclub-demo.web.app`) & Stretch Golf Showcase

- **Live URL:** `https://refuge-golfclub-demo.web.app` (Firebase Hosting `ministry-demos`; current source in `neiljaywarner/refuge-club-demos/golfclub/lib/main.dart`).
- **Current Grade: C-** *(Polished single-screen Material 3 look with `Cedar Hollow Golf Club`, 6 tee times, 4-player max logic, and clean guest banner — **but `teeTimes` is a hardcoded Dart list wiped on every browser reload**).*
- **Target Architecture (`#82`, `#87`, + Optional Post-B+ Community Stretch):**
  - **Club Vertical B+ Track (`#82` + `#87` — shared persistent tee-sheet vertical):**
    1. **Backend already on `main` (`#103` / `9cf76b0`):** additive `club_slots`/`club_signups` tables + transactional `POST /api/v1/clubs/{club}/slots/{id}/signup` (enforcing max 4 players -> HTTP `409 {error: "full"}` + moving guest from prior slot) + `x-club-guest` header privacy isolation + `config.flavor == 'demo'` guard.
    2. **Remaining client/CORS/app slices (`#82`, `#87`):** add `ClubSlot`/`ClubSignup`/`ClubApiClient` (`x-club-guest`) in `packages/refuge_core`, restrict Caddy `/api/v1/clubs/*` CORS for the club web origins allowing `x-club-guest`, move the Flutter app into `apps/golfclub` (`#90` closed superseded with branch `cursor/golf-tee-sheet-b466` preserved), and add `#87` honest connection chip (**Live: shared with everyone** vs **Can't reach the server, retrying**).
    3. **Verification:** Pass dual-browser Playwright race test + Maestro flow (sign up, reload, still signed up, cancel) against deployed backend and Hosting site.
  - **Post-Core-B+ Community Stretch Track (`Fairway Oaks Golf Club` inside Refuge Shell):**
    - Once Northstar Core B+ (`#47` + `#48`) is redeployed and passes live Maestro verification, add a neutral club community preset (`?demo=golf` / workspace switcher) inside the core community shell demonstrating Spaces (`Tee Sheet Talk`, `Course Conditions`, `Tournament Pairings`), 3 member personas, and modular Course/Mux/Huddle integration with **zero private-app source code**.

---

## 6. Running Club Demo (`refuge-runclub-demo.web.app`)

- **Live URL:** `https://refuge-runclub-demo.web.app` (Firebase Hosting `ministry-demos`; current source in `neiljaywarner/refuge-club-demos/runclub/lib/main.dart`).
- **Current Grade: C-** *(Shows 3 weekly runs — Track Tuesday, Social Run, Saturday Long Run — and 3 pace groups each with instant toggle, **but backed only by in-memory `runs` & `_mine` wiped on reload**).*
- **Target (`#83` -> Club Vertical B+):**
  1. **Backend already on `main` (`#103` / `9cf76b0`):** reuses `#82`'s `club_slots` and `club_signups` backend with `capacity = NULL` (uncapped RSVP lists), Lakeside seeded runs (`lakeside-saturday`, `lakeside-tuesday`, `lakeside-thursday`), `x-club-guest` isolation, and single-group-per-run move rule.
  2. **Remaining client slices (`#83` after `#82` client/CORS lands; `#93` closed superseded with branch `cursor/runclub-live-rsvp-924a` preserved):** port `apps/runclub` in this workspace using `refuge_core` `ClubApiClient` (`x-club-guest`), persist guest `clientId` + display name in `localStorage`, show live `"N going"` counts + first few names with 5-second polling or manual refresh, and reuse `#87`'s honest live/offline chip.
  3. Update banner wording to clearly state shared demo data with guest names and verify across two independent browser contexts via Playwright + Maestro after deploy.

---

## 7. Cohort & Course Guild Track (Guild Architecture Contract — `#61`–`#62`, `#76`–`#81`)

- **Hosting & Repo Boundary:** Application code stays strictly in its private repository. Public `refuge-demo` defines **only the tenant-neutral shared contract, JSON Schema, module stubs, and package interfaces**. Zero private client copy, emails, or proprietary UX flows enter `refuge_core`.
- **Current Track State:** **Unscored publicly (`Schema Drafted — C+ architecture readiness`)**.
- **Critical Architecture Requirements Recorded in `#76`–`#81`:**
  1. **Multi-tenant Cost & Sync Decision (`#78`, ADR-011):** Document **one Cloud SQL / Postgres instance, one database per tenant**, and finalize PowerSync Open Edition topology (per-tenant OE service vs parameterized multi-connector rules) ensuring zero cross-tenant sync.
  2. **Identity Contract (`#77`):** Firebase `uid` == `member_roles.user_id` == `space_members.user_id` == asymmetric-JWKS PowerSync JWT `sub`; DB role table is always authoritative over client claims.
  3. **Author-Only Reflections (`#76`):** Post-level `author_only` privacy enforced on Serverpod upload AND PowerSync sync streams (second learner receives zero rows) AND excluded from PostHog analytics.
  4. **Role Aliases & Pack Isolation (`#79`, `#81`):** Keep 4 core roles (`owner`, `admin`, `moderator`, `member`), support tenant pack label aliases (`educator`, `facilitator`, `learner`), and keep private tenant templates outside `packages/refuge_core`.
  5. **Opaque Media Metadata (`#80`):** Allow optional `mux_playback_id` and `scripture_refs[]` on post/session metadata while keeping Mux SDK completely outside `refuge_core`.
  6. **Composable Modules (`refuge_courses`, `refuge_mux`, `refuge_stream_call`):** Interactive UI/playback stubs + verify scripts built behind neutral interfaces after B+ gate so any guild/cohort demo can adopt them once API keys are configured.

---

## 8. Priority Sequence Summary (Highest Business Impact First)

1. **Deploy & Verify Core Northstar B+ (`#47`, `#48`)** -> redeploy merged `#107` + `#108` onto `demo.refugesite.com` and run desktop/mobile checks to unlock partner-ready "sell from" live community demo.
2. **Align Sales Site (`#60`)** -> bring "sell with" marketing host (`https://salesdemo.refugesite.com`) up to `$49/mo` honesty bar.
3. **Finish Shared Club Client/CORS/Apps (`#82`, `#87`, `#83`) & Post-B+ Stretch (`Golf` / `Courses` / `Mux` / `GetStream` stubs)** -> wire client apps onto `#103`'s merged Postgres backend (`x-club-guest`) and prove pluggable media/realtime modules.
4. **Ops Hardening & Registry Rollout (`#85`, `#86`, `#73` R2 credentials, `#45` pinned PowerSync, live VPS `pub.refugesite.com` append/publish after `#106`)** -> move flagship demo to **Grade A-** and unblock `bemademo` (`#70`) & cohort guild adoption (`#62`–`#69`, `#76`–`#81`).