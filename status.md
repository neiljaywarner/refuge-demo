# Live Sprint Status (`status.md`)

> **Cross-Linked Tracked Docs:** [Saturday PM Plan & Status (`28nov_pm_plan_and_status.md`)](./28nov_pm_plan_and_status.md) · [All Demo Grades (`demo_readiness_all_demo_grades.md`)](./demo_readiness_all_demo_grades.md) · [Packages & Modules Status (`refuge_packages_status.md`)](./refuge_packages_status.md) · [Live Handoff (`28nov_1218am_status_and_progress.md`)](./28nov_1218am_status_and_progress.md) · [Workspace Rules (`AGENTS.md`)](./AGENTS.md) · [README](./README.md) · [Spike Plan (`27novminirefugedemospike.md`)](./27novminirefugedemospike.md) · [Wiki Home](./docs/wiki/Home.md) · [Ops Runbook](./docs/ops.md)
>
> **Last Updated:** `2026-11-28 16:57 CT` (`America/Chicago`) · **Repository:** [`neiljaywarner/refuge-demo`](https://github.com/neiljaywarner/refuge-demo) · **HEAD (`main`):** `67ce03a` (PR `#84`, Closes `#46`)

---

## 0. LIVE WIP TL;DR (Active In-Flight Work — Never Wonder)

| Field | Live Status at `2026-11-28 16:57 CT` |
| :--- | :--- |
| **Live Demo Grade** | **`B`** on [`https://demo.refugesite.com`](https://demo.refugesite.com) (`PR #84` / `67ce03a` merged & live; visitor posts survive reload; Maestro desktop & mobile screenshots verified) |
| **Actively Happening Right Now** | Opening **Docs Hub PR** (`9 <= 10` files: `status.md`, `stretch_goals.md`, `28nov_pm_plan_and_status.md`, `demo_readiness_all_demo_grades.md`, `refuge_packages_status.md`, `28nov_1218am_status_and_progress.md`, `README.md`, `AGENTS.md`, `.cursor/rules/ticket-bdd.mdc`) via GitHub MCP (`Part of #38`, `Closes #40`) |
| **Open PRs Watching CI / Review** | `Docs Hub PR` (`#38`, `#40`, opening now) · `PR #73` (`#4` R2 backups waiting on bucket keys) · `PR #89` (`#88` Test Lab `aapt2` fix) |
| **Next Up (Priority Queue)** | **1.** Squash-merge Docs Hub PR when CI greens -> **2.** **`#47`** (second space `Workshop Notes` + 3 seeded people) -> **3.** **`#48`** (persistent Direct Messages -> **Grade B+**) -> **4.** Post-B+ Stretch (`Fairway Oaks` golf community + `Course` / `Mux` / `GetStream` stubs) |
| **Recent Cross-Repo Actions** | Updated global `GEMINI.md` + repo rules (`status.md` `LIVE WIP TL;DR` rule + Dart 3.10+ `=>`/dot-shorthand/`HookWidget` idioms); filed Dart LOC/token issues (`#95`, `refuge#1040`, `refuge-club-demos#4`, `refuge-salesdemo#8`, plus workspace tracker issues) |
| **Session & Context Status** | Context ~41% remaining; untracked local takeover prompt saved at `5pm_fresh_session_takeover_prompt.md` for seamless fresh-window continuation |

---

## 1. TL;DR

- **Live Marketing Grade (`https://demo.refugesite.com`):** **Grade B** — PR `#84` (`Closes #46`) is squash-merged on `main` (`67ce03a`) and live on the VPS. Visitors can write posts in `Show & Tell`, open post/gathering detail pages (`#74`), and reload the browser without losing their posts, verified by live Maestro desktop (`1280x900`) and mobile (`390x844`) screenshots.
- **Immediate Path to Grade B+:**
  1. **`#47`:** Render second space (`Workshop Notes`) and 3 seeded fictional people (`Maya Chen`, `Alex Rivera`, `Priya Nair`) on first paint.
  2. **`#48`:** Add persistent Direct Messages card surviving browser reload (`DemoDirectMessage` + `DemoLocalStore`) + full B+ Maestro proof.
- **Portfolio & Platform Expansion:** See [`demo_readiness_all_demo_grades.md`](./demo_readiness_all_demo_grades.md) for all 6 demo tracks (`demo`, `salesdemo`, `bemademo`, `golfclub`, `runclub`, Cohort Guild contract) and [`refuge_packages_status.md`](./refuge_packages_status.md) for SemVer/Forgejo readiness across all Refuge modules (`refuge_core`, `refuge_ui`, `refuge_clubs`, `refuge_courses`, `refuge_mux`, `refuge_stream_call`, etc.).
- **Open Infrastructure / Cross-Track Work (`PR #73`, `PR #89`, `#60`–`#88`):**
  - `PR #73` (`#4`): Nightly Postgres backups to Cloudflare R2 + restore test (waiting on R2 bucket keys).
  - `PR #89` (`#88`): Test Lab package-name `aapt2` fix.
  - `#60`–`#87`: Salesdemo `$49/mo` honesty alignment, multi-tenant spaces schema (`#61`–`#81`), shared club backend (`#82`, `#83`, `#87`), `/status` trimming (`#85`), and 15-minute uptime checks (`#86`).

---

## 2. Executive Summary

| Track | State | Progress Summary |
| :--- | :---: | :--- |
| **Core Demo (`demo.refugesite.com` — Grade B -> B+)** | 🟡 | `#43`, `#74`, `#84` (`#46`) live & Maestro-verified (Grade B); `#47` & `#48` remaining today for Grade B+. |
| **Marketing / Sales (`salesdemo.refugesite.com` — `#75`, `#60`)** | 🟡 | Static site live with committed Caddy vhost (`PR #75`); awaiting `#60` `$49/mo` / `Coming soon` / roadmap sync PR. |
| **VPS Hosting, Caddy & Isolation (`#2`, `#3`, `#5`, `#34`, `#36`)** | 🟢 | Isolated Postgres 16 + dual Serverpod 4 containers + self-hosted PowerSync OE proof (`#35`) all live and healthy. |
| **Android, Patrol, Marionette & Firebase Test Lab (`#50`–`#59`, `#88`)** | 🟢 | Gradle/`:app`, Patrol `4.10.0`, Marionette `0.7.0`, Semantics accessibility, and manual FTL workflow on `main`; PR `#89` fixes `aapt2`. |
| **Club Demos & Forge Modules (`#15`, `#61`–`#83`, `#87`)** | 🟡 | `#82` shared Postgres club backend in progress; Forgejo `pub.refugesite.com` (`#15`) and post-B+ Stretch stubs queued after B+. |
| **Backups, Monitoring & Security (`#4`, `#45`, `#85`, `#86`)** | 🟡 | R2 backup scripts ready (`PR #73`), `/status` DB-name trim (`#85`), uptime workflow (`#86`), and PowerSync tag pin (`#45`) queued. |

---

## 3. Priority GitHub Issues Queue (Global Snapshot)

| Priority | Issue | Scope | Status | Next Step / Gate |
| :---: | :---: | :--- | :---: | :--- |
| **Done** | `#1`,`#2`,`#5`,`#14`,`#34`,`#36`,`#41`,`#46`,`#71`,`#72` | Skeleton, isolation, wiki, PowerSync proof, salesdemo vhost, redaction, post+reload (B), Material icons | `CLOSED` | — |
| **1** | `#47` | Second space (`Workshop Notes`) + 3 seeded people on first paint | `IN-PROGRESS` | Next code PR |
| **2** | `#48` | One direct message surviving reload (**completes Grade B+**) | `PENDING` | Starts right after `#47` merges |
| **3** | `#38`, `#40` | Sync cross-linked status hubs & eliminate broken links to untracked notes | `IN-PROGRESS` | Docs Hub PR via GitHub MCP |
| **4** | `#60`, `#31` | `$49/mo` proposed pricing, `Coming soon` snackbar, honest roadmap across `salesdemo` & `demo` | `OPEN` | Package constants + cross-repo PRs |
| **5** | `#82`, `#87`, `#83` | Live golf tee sheet & run club pace RSVPs on shared Serverpod/PG backend + live status chip | `OPEN` | `#82` -> `#87` -> `#83` |
| **6** | `#85`, `#86`, `#4`/`PR #73`, `#45`, `#88`/`PR #89` | Trim `/status` DB fields, 15m uptime workflow, R2 backups, pin PowerSync image, fix `aapt2` | `OPEN` | Review/merge PRs `#73`, `#89` & small follow-up PRs |
| **7** | `#61`–`#70`, `#76`–`#81`, `#15` | Multi-tenant spaces templates, ADR-011 PowerSync topology, BEMA forge app, Forgejo `pub.refugesite.com` | `OPEN` | Freeze `#62` schema -> `#63` models |
| **Stretch** | Post-B+ Stretch Gate | Neutral Golf-Club community showcase, Course module + Mux stub, GetStream huddle stub | `LOCKED (Wait for B+)` | Starts only after `#48` live Maestro proof |

---

## 4. Milestones & Mini-Milestones

| ID | Milestone / Mini-Milestone | Issues / PRs | Start (CT) | End (CT) | State | Proof & Notes |
| :---: | :--- | :---: | :---: | :---: | :---: | :--- |
| **M1–M4** | VPS bootstrap, Wiki/ADRs, Dual Serverpod isolation, Fallback HTML, `refuge_core 0.1.0`, Neutral shell | `#13`, `#16`–`#25` (`Closes #1`, `#2`, `#5`, `#14`) | Nov 27 `23:08` | `01:02` | `COMPLETE` | HTTP/2 200 live; ratchet `97.44% >= 85%` |
| **PS** | Self-hosted PowerSync OE proof (1GB WAL cap, offline write + second read) | `#35` (`Closes #34`) | `01:16` | `01:49` | `COMPLETE` | Live & CI `verify_powersync.sh` |
| **SP** | Seeded `Show & Tell` space + first post on first paint | `#43` (`#42`) | `02:02` | `09:22` | `COMPLETE` | `f087d96` merged; live on `demo.refugesite.com` |
| **M-Mob** | Redaction, Android `:app`, Patrol `4.10.0`, FTL runner/workflow, Material icons, detail views, `salesdemo` Caddy vhost | `#44`, `#50`, `#52`, `#55`, `#57`, `#59`, `#74`, `#75` | `09:30` | `14:41` | `COMPLETE` | Landed on `main` |
| **M-46** | **Grade B:** `Show & Tell` composer + reload persistence (`DemoLocalStore`) + Semantics + Maestro desktop & mobile proof | PR `#84` (`Closes #46`) | `09:53` | `16:15` | `COMPLETE` | Squash-merged (`67ce03a`); screenshots inspected |
| **M-Docs** | Cross-linked PM plan (`28nov_pm_plan_and_status.md`), `demo_readiness_all_demo_grades.md`, `refuge_packages_status.md`, `status.md`, `README.md` | `#38`, `#40` | `16:15` | `~16:50` | `IN-PROGRESS` | Publishing via GitHub MCP |
| **M-47** | Second space (`Workshop Notes`) + 3 seeded people (`Maya Chen`, `Alex Rivera`, `Priya Nair`) + Maestro proof | `#47` | `~16:50` | `~17:15` | `IN-PROGRESS` | Starting BDD red tests next |
| **M-48** | **Grade B+:** 1 direct message surviving reload + full B+ Maestro proof | `#48` | `~17:15` | `~17:45` | `PENDING` | Immediately after `#47` |

---

## 5. Reverse-Chronological Activity Log (Newest First)

| Timestamp (CT) | Event | Status | Details & Proof |
| :--- | :--- | :---: | :--- |
| **`2026-11-28 16:57`** | **5:00 PM Sync: Rules, `LIVE WIP TL;DR`, `stretch_goals.md`, Dart LOC/Token Issues & Fresh Takeover Prompt** | `IN-PROGRESS` | Added Section 0 `LIVE WIP TL;DR` rule & modern Dart 3.10+ (`=>`, dot-shorthand, `HookWidget`) rule in `GEMINI.md`/`AGENTS.md`/`.cursor/rules/`; updated `stretch_goals.md` for 5pm CT; created Dart LOC/token issues (`#95`, `refuge#1040`, `refuge-club-demos#4`, `refuge-salesdemo#8`); prepared `5pm_fresh_session_takeover_prompt.md`; pushing Docs Hub PR now. |
| **`2026-11-28 16:42`** | **Portfolio Scorecards Created & Merged `#46` Screenshot Verified** | `COMPLETE` | Verified merged `#46` `46_after_reload.png` live on `https://demo.refugesite.com`; created `demo_readiness_all_demo_grades.md` & `refuge_packages_status.md`; refreshed `status.md`, `28nov_1218am_status_and_progress.md`, `README.md`; verified VPS `/tmp` has zero leftover deploy tarballs. |
| **`2026-11-28 16:15`** | **Grade Moves C -> B (`PR #84` / `Closes #46` Squash-Merged `67ce03a`)** | `COMPLETE` | Merged `origin/main` Material icons (`#74`) + `Show & Tell` reload-persistent composer (`#46`); all 4 CI jobs + CodeRabbit passed; deployed static web bundle to VPS `sites/demo`; renamed `28nov_am_plan_and_status.md` -> `28nov_pm_plan_and_status.md` with full GitHub (48) & Maestro (10) MCP tool inventories. |
| **`2026-11-28 10:00–14:41`** | **Android `:app`, Patrol `4.10.0`, FTL Workflow, Material Icons & `salesdemo` Vhost Merged** | `COMPLETE` | Squash-merged `#44` (`367cc24`), `#50` (`73003ac`), `#52` (`63ac07c`), `#55` (`2bb9146`), `#57` (`82f4814`), `#59` (`84ee7a0`), `#74`, `#75`. |
| **`2026-11-28 09:22`** | **`#43` Merged (`f087d96`): `Show & Tell` + First Post Live** | `COMPLETE` | Seeded space and welcome post visible on first paint on `https://demo.refugesite.com`. |
| **`2026-11-28 01:49`** | **Self-Hosted PowerSync Proof Merged (`#35` / `Closes #34`)** | `COMPLETE` | Offline `maker_messages` write + second-client read passing live (`c3d21541-...`) and in CI (`423c53b0-...`) with 1 GB slot WAL cap. |
| **`2026-11-28 00:47–01:02`** | **Live TLS & Neutral Shell Deployed (`#21`–`#25`, `Closes #1`)** | `COMPLETE` | Both HTTPS hosts serving HTTP/2 200; initial Grade C reached; LCOV ratchet `97.44% >= 85%`. |
| **`2026-11-27 23:12–23:52`** | **VPS Bootstrap, Wiki/ADRs, Isolation & Caddy CI Merged (`#13`, `#16`–`#19`)** | `COMPLETE` | Dual Serverpod 4 containers, isolated Postgres 16 DBs, CI privacy gate & routing proof green. |

---

## Appendix AV — Automated Verifications Summary

Full per-tool inventories (GitHub MCP 48 tools, Maestro MCP 10 tools + CLI runner, Marionette MCP 20 tools, Patrol MCP 6 tools, Dart MCP 13 tools) live in [`28nov_pm_plan_and_status.md`](./28nov_pm_plan_and_status.md#appendix-a--automated-verifications--complete-mcp-tool-inventories).
- **CI Gates (`.github/workflows/ci.yml`):** `infra-validate` (secret/PII/origin-IP regex scan, shellcheck, Patrol/FTL/Caddy checks), `server-and-isolation` (Serverpod 4 format/analyze + Docker PG isolation), `packages-and-ratchet` (`verify_demo_android.sh`, `dart format`, `dart analyze --fatal-infos`, `refuge_core` test + `85%` LCOV ratchet, `firebase_test_lab_support_test.dart`, `flutter test apps/demo/test`, release web build, `verify_demo_web_fonts.sh`), and `powersync-proof` (`verify_powersync.sh`).

## Appendix M — Manual & Visual Verifications

Live visual checklist (M1–M7) is maintained with exact reproduction steps and inspected screenshot status in [`28nov_pm_plan_and_status.md`](./28nov_pm_plan_and_status.md#appendix-m--manual--visual-verifications-filled-out) (M1–M3 **PASS** for Grade B on `67ce03a`; M4–M5 active for `#47`/`#48` Grade B+).
