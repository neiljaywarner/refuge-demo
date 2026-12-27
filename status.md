# Live Sprint Status (`status.md`)

> **Cross-Linked Tracked Docs:** [3 Dec Status (`3dec_status.md`)](./3dec_status.md) · [Saturday PM Plan & Status (`28nov_pm_plan_and_status.md`)](./28nov_pm_plan_and_status.md) · [All Demo Grades (`demo_readiness_all_demo_grades.md`)](./demo_readiness_all_demo_grades.md) · [Packages & Modules Status (`refuge_packages_status.md`)](./refuge_packages_status.md) · [Live Handoff (`28nov_1218am_status_and_progress.md`)](./28nov_1218am_status_and_progress.md) · [Workspace Rules (`AGENTS.md`)](./AGENTS.md) · [README](./README.md) · [Spike Plan (`27novminirefugedemospike.md`)](./27novminirefugedemospike.md) · [Wiki Home](./docs/wiki/Home.md) · [Ops Runbook](./docs/ops.md) · [Private Pub Guide](./docs/private_pub_registry.md)
>
> **Last Updated:** `2026-12-27 00:45 CT` · **Base checked:** `39dd0b1` (`main`, `#263`)

---

## 0. LIVE WIP TL;DR (Current In-Flight Tasks — Never Wonder)

**2026-12-27 wiki refresh for Music Clubs (`#259`):** `docs/wiki/` covers Music Clubs, the sales demo, and the K-pop Listening Club page from `#257`. This branch is merged with `main` at `39dd0b1`, which includes `#258`, `#261`, `#262`, and `#263`. Invite-only auth is merged on `main` in `#252` and is not deployed. The live host at `demo.refugesite.com` still serves Northstar Maker Collective. The sales-site source on `refuge-salesdemo` `main` includes the Music Club section after `#55`, and the live sales website still shows the previous use-cases page. This docs slice does not deploy.

**2026-12-26 K-pop self-serve demo sandbox (`#258` on `main`, not deployed):** opt-in first-verified-email organizer bootstrap, public sandbox notice, and a guarded daily club reset script. `#261`, `#262`, and `#263` followed with loading, welcome-card, wiki, and verify-email polish. This slice does not deploy.

**2026-12-26 K-pop Listening Club wiki (`Part of #212`, `#257`):** `docs/wiki/K-pop-Listening-Club.md` is on `main`. This docs slice does not deploy.

**2026-12-26 K-pop preteen safety and moderation (`#254` on `main`, not deployed):** posts, reports, hide/remove/blur, timed mutes, space pause, opt-in direct messages and an append-only audit log, all enforced by the server.

**2026-12-26 K-pop invite-only auth and server roles (`#252` on `main`, not deployed):** adds `/api/v1/club-auth/**` (Firebase ID token checks, hashed revocable invites, organizer/moderator/member enforced on the server) and the sign-in flow. Stays off until a Firebase project ID and web API key are configured. No live sign-in has been run yet.

**2026-12-26 K-pop Demo Mode routing (`#251`, replaces `#250`):** `/demo/kpop-club` is the zero-login demo and `/` on `kpop*` hosts is the invite-only entry.

| Field | Live Status at `2026-12-27 00:45 CT` |
| :--- | :--- |
| **Live Demo Grade** | **`B`** in `main` docs on [`https://demo.refugesite.com`](https://demo.refugesite.com) (`PR #84` / `67ce03a` live; `#107`/`#108` on `main` awaiting redeploy + live B+ check). This PR does not deploy. |
| **Actively Happening Right Now** | Music Clubs wiki refresh on `#259`, merged with `main` at `39dd0b1`. This slice does not deploy. |
| **Completed Since Dec 7** | `#118`/`#119` (`Closes #114`), `#120`/`#121` (`Part of #112`), `#123`/`#124` (`Part of #60`), `#125`–`#130` (`#82`/`#83`/`#87` Golf & Run Clubs), `#131` (`Closes #81`), `#176` (`refuge_course_video`), `#211`, `#214`, `#213`, `#217`, `#226`, `#227`, `#218`, `#228`, `#233`, `#235`, `#149`, `#238`, `#175`, `#236`, `#241`, `#244`, `#246`, `#253`, `#234`, `#251`, `#252`, `#254`, `#257`, `#258`, `#261`, `#262`, and `#263` merged on `main`. |
| **Next Up (Priority Queue)** | **1.** Keep `#259` wiki notes honest -> **2.** Wait for review -> **3.** Do not merge. Do not deploy |
| **Recent Cross-Repo Actions** | `neiljaywarner/refuge-powersync-demo` at `026053a` (`#198` merged; `#199` + `#200` CI green in stack; `#205` fixing `#202`; `#197` queued for `refuge_course_video`). |

---

## 1. TL;DR

- **Live Marketing Grade (`https://demo.refugesite.com`):** **Grade B** — PR `#84` (`Closes #46`) is squash-merged on `main` (`67ce03a`) and live on the VPS. Visitors can write posts in `Show & Tell`, open post/gathering detail pages (`#74`), and reload the browser without losing their posts, verified by live Maestro desktop (`1280x900`) and mobile (`390x844`) screenshots.
- **Immediate Path to Grade B+:**
  1. **Merged in git:** `#47` is on `main` as `#107` (Workshop Notes and three seeded members). `#48` is on `main` as `#108` (a direct message that survives reload).
  2. **Still outstanding:** redeploy the demo and run the live B+ check. This docs change does not deploy, so the live grade stays **B**.
- **Portfolio & Platform Expansion:** See [`demo_readiness_all_demo_grades.md`](./demo_readiness_all_demo_grades.md) for all 6 demo tracks (`demo`, `salesdemo`, `bemademo`, `golfclub`, `runclub`, Cohort Guild contract) and [`refuge_packages_status.md`](./refuge_packages_status.md) for SemVer/Forgejo readiness across all Refuge modules (`refuge_core`, `refuge_ui`, `refuge_clubs`, `refuge_courses`, `refuge_mux`, `refuge_stream_call`, etc.).
- **Infrastructure / Cross-Track Work:**
  - `PR #106` (`46c8d83`, `Closes #15`): Forgejo 15 private Pub registry compose/Caddy/CLI/CI proof merged; live VPS safe-append and initial publish remain manual VPS steps.
  - `PR #103` (`9cf76b0`, `Part of #82`/`#83`): Shared Postgres club booking/RSVP backend with `x-club-guest` privacy isolation and `demo` flavor scoping merged (`#90`/`#93` closed superseded with branches preserved).
  - `PR #110` (`5a06b96`) & `PR #116` (`2b69394`): Split `just format`/`analyze`/`test`/`status` recipes + `.cursor/rules/demo-gates.mdc`, and generated-file CodeRabbit exclusions merged.
  - `PR #73` (`af10a21`, `Part of #4`) & `PR #89` (`9cd6885`, `#88`): Backup/restore tooling and Test Lab `aapt2` fix merged; live R2 provisioning remains open on `#4`.

---

## 2. Executive Summary

| Track | State | Progress Summary |
| :--- | :---: | :--- |
| **Core Demo (`demo.refugesite.com` — Grade B -> B+)** | 🟡 | `#43`, `#74`, `#84` (`#46`) live and checked (Grade B). `#107` and `#108` are on `main`. Live B+ waits on a redeploy and a check. |
| **Marketing / Sales (`salesdemo.refugesite.com` — `#75`, `#60`)** | 🟡 | Static site live with committed Caddy vhost (`PR #75`); awaiting `#60` `$49/mo` / `Coming soon` / roadmap sync PR. |
| **VPS Hosting, Caddy & Isolation (`#2`, `#3`, `#5`, `#34`, `#36`)** | 🟢 | Isolated Postgres 16 + dual Serverpod 4 containers + self-hosted PowerSync OE proof (`#35`) all live and healthy. |
| **Android, Patrol, Marionette & Firebase Test Lab (`#50`–`#59`, `#88`, `#91`)** | 🟢 | Gradle/`:app`, Patrol `4.10.0` journeys (`#92`), Marionette `0.7.0`, Semantics accessibility, `aapt2` (`#89`), and manual FTL workflow on `main`. |
| **Private Pub Registry & Club Demos (`#15`, `#82`, `#83`, `#87`)** | 🟡 | Forgejo registry repo/CI (`#106` closes `#15`), `refuge_ui 0.1.0` (`#102`), and shared club backend (`#103`) merged; VPS publish + `ClubApiClient`/CORS/apps (`#82`/`#83`) next. |
| **Backups, Monitoring & Security (`#4`, `#45`, `#85`, `#86`)** | 🟡 | R2 backup tooling merged (`PR #73`); R2 credentials (`#4`), `/status` DB-name trim (`#85`), uptime workflow (`#86`), and PowerSync tag pin (`#45`) open. |

---

## 3. Priority GitHub Issues Queue (Global Snapshot)

| Priority | Issue | Scope | Status | Next Step / Gate |
| :---: | :---: | :--- | :---: | :--- |
| **Done** | `#1`,`#2`,`#5`,`#14`,`#15`,`#34`,`#36`,`#41`,`#46`,`#71`,`#72`,`#91`,`#116` | Skeleton, isolation, wiki, Forgejo repo/CI, PowerSync proof, `salesdemo` vhost, redaction, post+reload (B), icons, Patrol journeys | `CLOSED` | — |
| **1** | `#47` | Workshop Notes + three seeded members on first paint | `MERGED` | `#107` is on `main`. Live host has not been redeployed. |
| **2** | `#48` | One direct message surviving reload | `MERGED` | `#108` is on `main`. Live B+ check is still open. |
| **3** | `#38`, `#40` | Sync cross-linked status hubs & eliminate broken links to untracked notes | `MERGED` | PR `#96` merged (`de2cecb`, closes `#40`) |
| **4** | `#114` | Enforce Dart 100-char width, expression bodies, dot shorthands | `IN-PROGRESS` | `#118` enforcement merged (`55ac129`); repo-wide apply PR (`style/114-apply-dart-310`, `Closes #114`) in review |
| **5** | `#82`, `#87`, `#83` | Live golf tee sheet & run club pace RSVPs on shared backend + live status chip | `OPEN` | `#103` backend merged; `ClubApiClient` (`x-club-guest`), CORS, `#87` chip, `apps/golfclub`/`runclub` next (`#90`/`#93` closed superseded) |
| **6** | `#60`, `#31` | `$49/mo` proposed pricing, `Coming soon` snackbar, honest roadmap across `salesdemo` & `demo` | `OPEN` | Package constants + cross-repo PRs |
| **7** | `#85`, `#86`, `#4`, `#45` | Trim `/status` DB fields, 15m uptime workflow, verify R2 provisioning, pin PowerSync image | `OPEN` | Backup tooling (`#73`) and `aapt2` fix (`#89`) are already merged |
| **8** | `#61`–`#70`, `#76`–`#81` | Multi-tenant spaces templates, ADR-011 PowerSync topology, BEMA forge app (`pub.refugesite.com` VPS publish) | `OPEN` | Freeze `#62` schema -> `#63` models + live VPS Forgejo publish (`#106`) |
| **Stretch** | Post-B+ Stretch Gate | Neutral Golf-Club community showcase, Course module + Mux stub, GetStream huddle stub | `LOCKED (Wait for B+)` | Starts only after `#48` live verification |

---

## 4. Milestones & Mini-Milestones

| ID | Milestone / Mini-Milestone | Issues / PRs | Start (CT) | End (CT) | State | Proof & Notes |
| :---: | :--- | :---: | :---: | :---: | :---: | :--- |
| **M1–M4** | VPS bootstrap, Wiki/ADRs, Dual Serverpod isolation, Fallback HTML, `refuge_core 0.1.0`, Neutral shell | `#13`, `#16`–`#25` (`Closes #1`, `#2`, `#5`, `#14`) | Nov 27 `23:08` | `01:02` | `COMPLETE` | HTTP/2 200 live; ratchet `97.44% >= 85%` |
| **PS** | Self-hosted PowerSync OE proof (1GB WAL cap, offline write + second read) | `#35` (`Closes #34`) | `01:16` | `01:49` | `COMPLETE` | Live & CI `verify_powersync.sh` |
| **SP** | Seeded `Show & Tell` space + first post on first paint | `#43` (`#42`) | `02:02` | `09:22` | `COMPLETE` | `f087d96` merged; live on `demo.refugesite.com` |
| **M-Mob** | Redaction, Android `:app`, Patrol `4.10.0`, FTL runner/workflow, Material icons, detail views, `salesdemo` Caddy vhost | `#44`, `#50`, `#52`, `#55`, `#57`, `#59`, `#74`, `#75` | `09:30` | `14:41` | `COMPLETE` | Landed on `main` |
| **M-46** | **Grade B:** `Show & Tell` composer + reload persistence (`DemoLocalStore`) + Semantics + Maestro desktop & mobile proof | PR `#84` (`Closes #46`) | `09:53` | `16:15` | `COMPLETE` | Squash-merged (`67ce03a`); screenshots inspected |
| **M-Docs** | Cross-linked PM plan (`28nov_pm_plan_and_status.md`), `demo_readiness_all_demo_grades.md`, `refuge_packages_status.md`, `status.md`, `README.md` | `#38`, `#40` (`#96`) | Nov 28 `16:15` | `2026-12-06` | `MERGED` | Squash-merged (`de2cecb`, closes `#40`) |
| **M-47** | Workshop Notes + three seeded members | `#47` / `#107` | `2026-12-03` | `2026-12-03` | `MERGED` | On `main` (`a54ae87`). Live redeploy has not happened. |
| **M-48** | Direct message surviving reload | `#48` / `#108` | `2026-12-03` | `2026-12-04` | `MERGED` | On `main` (`ba2d9b2`). Live B+ check is still open. |
| **M0a / M0b** | `refuge_ui 0.1.0` + Forgejo 15 private Pub registry compose/Caddy/CLI/CI | `#102`, `#106` (`Closes #15`) | `2026-12-03` | `2026-12-06` | `MERGED` | `730231c` & `46c8d83` on `main`; VPS Caddy append & publish remain |
| **M-Clubs** | Shared Postgres club booking/RSVP backend (`x-club-guest` isolation, `demo` flavor guard) | `#103` (`Part of #82`/`#83`) | `2026-12-03` | `2026-12-06` | `MERGED` | `9cf76b0` on `main`; `#90`/`#93` closed superseded |
| **M-DX** | Split `just` gates, `.cursor/rules/demo-gates.mdc`, CodeRabbit generated filters | `#110`, `#116` | `2026-12-04` | `2026-12-06` | `MERGED` | `5a06b96` & `2b69394` on `main` |

---

## 5. Reverse-Chronological Activity Log (Newest First)

| Timestamp (CT) | Event | Status | Details & Proof |
| :--- | :--- | :---: | :--- |
| **`2026-12-06 22:36`** | **Reconciled `#96` after `#106`, `#103`, `#110`, `#116` Merged (`#90`/`#93`/`#109` Closed)** | `IN-PROGRESS` | Merged `#106` (`46c8d83`, closes `#15`), `#103` (`9cf76b0`), `#110` (`5a06b96`), and `#116` (`2b69394`) to `main`; closed superseded `#109`, `#93`, `#90` (`#90`/`#93` branches preserved); fixed remaining CLI review findings across PR `#96` (`Closes #40`). |
| **`2026-11-28 16:57`** | **5:00 PM Sync: Rules, `LIVE WIP TL;DR`, `stretch_goals.md`, Dart LOC/Token Issues & Fresh Takeover Prompt** | `COMPLETE` | Added Section 0 `LIVE WIP TL;DR` rule & modern Dart 3.10+ (`=>`, dot-shorthand, `HookWidget`) rule in `GEMINI.md`/`AGENTS.md`/`.cursor/rules/`; updated `stretch_goals.md` for 5pm CT; created Dart LOC/token issues (`#95`, `refuge#1040`, `refuge-club-demos#4`, `refuge-salesdemo#8`). |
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
- **CI Gates (`.github/workflows/ci.yml` + `club-slots.yml`):** `infra-validate` (secret/PII/origin-IP regex scan, shellcheck, Patrol/FTL/Caddy checks), `server-and-isolation` (Serverpod 4 format/analyze + Docker PG isolation), `packages-and-ratchet` (`verify_demo_android.sh`, `dart format`, `dart analyze --fatal-infos`, `refuge_core` test + `85%` LCOV ratchet, `firebase_test_lab_support_test.dart`, `forgejo_pub_cli_test.dart`, `flutter test packages/refuge_ui/test apps/demo/test`, release web build, `verify_demo_web_fonts.sh`), `powersync-proof` (`verify_powersync.sh`), `forgejo-pub-proof` (`verify_forgejo_pub.sh`), and `postgres-and-http` (`verify_club_slots.sh`).

## Appendix M — Manual & Visual Verifications

Live visual checklist (M1–M7) is maintained with exact reproduction steps and inspected screenshot status in [`28nov_pm_plan_and_status.md`](./28nov_pm_plan_and_status.md#appendix-m--manual--visual-verifications-filled-out) (M1–M3 **PASS** for Grade B on `67ce03a`. `#107` and `#108` are on `main`. The live B+ check stays open until the demo is redeployed.)