# Live Sprint Status (`status.md`)

> **Last Updated:** `2026-11-27 23:52 CT`
> **Repository:** [`neiljaywarner/refuge-demo`](https://github.com/neiljaywarner/refuge-demo) · **Epic:** `#12`
> **Master Execution Plan:** [`27novminirefugedemospike.md`](./27novminirefugedemospike.md)
> **Documentation & Wiki:** [`docs/wiki/Home.md`](./docs/wiki/Home.md) · [`README.md`](./README.md)

---

## 1. TL;DR

- **Goal:** Serve [`https://demo.refugesite.com`](https://demo.refugesite.com) (neutral Refuge demo) first, stand up our private **Forgejo 15 LTS `pub.dev` registry (`https://pub.refugesite.com`)** (`#15`) to publish `refuge_core` & `refuge_ui`, and then ship [`https://bemademo.refugesite.com`](https://bemademo.refugesite.com) (`#7`, `#6`, unofficial BEMA dark/red palette skin, **zero BEMA logo/artwork**) consuming those published packages!
- **Ticket Execution Order:** `#3 -> #14 -> #2 -> #5 -> #1 -> #8 -> #9 -> #10 -> #4 -> #15 (Private Pub Server) -> #7 & #6 (bemademo via Private Pub)` -> Live VPS Deploy.
- **Completed So Far:**
  - **PR [#13](https://github.com/neiljaywarner/refuge-demo/pull/13) (`Part of #3`) MERGED:** VPS bootstrap scripts, WASM-safe `infra/Caddyfile`, `.env.example`, `.coderabbit.yaml`, `docs/ops.md`, CI `infra-validate` green (`46110941978`).
  - **PR [#16](https://github.com/neiljaywarner/refuge-demo/pull/16) (`Closes #14`) MERGED:** `status.md`, `27novminirefugedemospike.md`, `README.md`, and complete `docs/wiki/` live on `main` (`46111940801`).
  - **PR [#17](https://github.com/neiljaywarner/refuge-demo/pull/17) (`Closes #2`) MERGED:** Dual Serverpod 4 containers + single Postgres 16 (`refuge_demo`/`refuge_demo_user` & `bema_demo`/`bema_demo_user`), CodeRabbit triage complete, Docker CI isolation verified (`46113425141`).
  - **PR [#18](https://github.com/neiljaywarner/refuge-demo/pull/18) (`Part of #5`) MERGED:** Fallback HTML, `verify_caddy_routing.sh` (real `caddy:2-alpine` host/no-cache/SPA/`.wasm` checks), hardened `verify_live_domains.sh`, and CI privacy/secret firewall (`46113938907`).
- **In Flight Right Now:**
  - **PR 1 of `#1` (`feat/1a-workspace-core-ratchet`):** Root Dart workspace (`pubspec.yaml`, `analysis_options.yaml`, `justfile`), non-decreasing LCOV coverage ratchet (`tool/check_coverage_ratchet.dart` + `.coverage_baseline`), and `packages/refuge_core 0.1.0` (`dart:analyze_files` = 0 errors).
- **Waiting On (Post-Code / Ask First):**
  - Live VPS deployment & Caddy TLS smoke check runs after all code PRs merge onto `main`.
  - **Ask First items** (never auto-executed): Backblaze B2 / Cloudflare R2 bucket choice (`#4`), demo-only Stream Video credentials if live video calls are desired (`#10`), and written BEMA artwork permission (`#7`).

---

## 2. Executive Summary

| Track | State | Progress Summary |
| :--- | :---: | :--- |
| **Repo, CI & CodeRabbit Governance (`#12`)** | 🟢 | `neiljaywarner/refuge-demo` live; `.coderabbit.yaml`, `infra-validate`, & `server-and-isolation` CI green on `main`. |
| **Documentation, Wiki, ADRs & Glossary (`#14`)** | 🟢 | **COMPLETE** (`PR #16` merged): `status.md`, `27novminirefugedemospike.md`, and `docs/wiki/` live on `main`. |
| **VPS Hosting & Caddy Config (`#3`)** | 🟡 | Scripts, Caddyfile, & ops guide merged in `PR #13`; waiting on final VPS deploy step. |
| **Per-App Isolation (`#2`)** | 🟢 | **COMPLETE** (`PR #17` merged, CI `46113425141`): cross-DB denial & fault isolation proven in Docker. |
| **Neutral `demo.refugesite.com` (`#5`, `#1`, `#8–#10`, `#4`)** | 🟡 | Caddy vhost routing & CI privacy gate merged (`#18`); opening `#1` PR-A (`refuge_core` + ratchet) now. |
| **Private Pub Registry (`#15`) & `bemademo` (`#7`, `#6`)** | ⚪ | `bemademo` builds AFTER `#4` + `#15`, consuming published `refuge_core` & `refuge_ui`. |

---

## 3. Active GitHub Issues Tracker

| Order | Issue | Scope | Status | Waiting On |
| :---: | :---: | :--- | :---: | :--- |
| **—** | `#12` | Epic: walking skeleton for `demo` and `bemademo` | `IN-PROGRESS` | Child issues `#1`–`#15` |
| **—** | `#11` | Manual setup steps for Neil (SSH + DNS done; vendor signups post-spike) | `PARTIAL` | B2/R2 pick (`#4`), Stream account (`#10`), BEMA logo reply (`#7`) |
| **—** | `#14` | Docs/Wiki/ADRs/Glossary/`status.md`/`27novminirefugedemospike.md` | `CLOSED (PR #16)` | — |
| **1** | `#3` | Host on RackNerd 8 GB VPS behind Caddy | `PR #13 MERGED` | Final live VPS deploy step |
| **2** | `#2` | Isolate apps: 1 Serverpod container & separate PG 16 DB/login per demo | `CLOSED (PR #17)` | — |
| **3** | `#5` | `demo.refugesite.com` vhost, fallback HTML & TLS verification | `PR #18 MERGED` | Live HTTPS check after deploy |
| **4** | `#1` | Monorepo (`packages/refuge_core`, `packages/refuge_ui`, neutral `apps/demo`), coverage ratchet, BDD tests, CI | `IN-PROGRESS` | Pushing PR-A (`refuge_core` + ratchet), then PR-B (`refuge_ui` + `apps/demo`) |
| **5** | `#8` | Seed fake personas & neutral/study content | `PENDING` | `#1` |
| **6** | `#9` | Transactional per-app nightly demo-reset job | `PENDING` | `#8` |
| **7** | `#10` | Protected & rate-limited demo token/mint endpoint | `PENDING` | `#1` *(Stream key waits on `ASK FIRST`)* |
| **8** | `#4` | Nightly `pg_dump` backups + verified scratch `pg_restore` | `PENDING` | `#2` *(off-box B2/R2 waits on `ASK FIRST`)* |
| **9** | `#15` | Self-hosted **Forgejo 15 LTS private `pub.dev` registry** (`pub.refugesite.com`) + publish `refuge_core` & `refuge_ui` | `PENDING` | `#4` + `pub` DNS `A` record |
| **10–11** | `#7`, `#6` | `apps/bemademo` consuming published packages from `pub.refugesite.com` + BEMA dark/red theme & `bemademo` vhost | `PENDING` | `#15` *(official artwork waits on BEMA reply)* |

---

## 4. Milestones & Mini-Milestones

| ID | Milestone / Mini-Milestone | Issues | Start | End / ETA | Status | Proof & Waiting On |
| :---: | :--- | :---: | :---: | :---: | :---: | :--- |
| **M1** | **VPS Bootstrap Scripts, Caddyfile & CI Gate** | `#3` | `23:08` | `23:12` | `COMPLETE` | [PR #13](https://github.com/neiljaywarner/refuge-demo/pull/13) (`dd24e7c5`), CI run `46110941978` |
| **M1b** | **In-Repo Wiki, 10 ADRs, Caddy Comparison, Glossary & Root Docs** | `#14` | `23:17` | `23:25` | `COMPLETE` | [PR #16](https://github.com/neiljaywarner/refuge-demo/pull/16) (`0ca04c8f`), CI run `46111940801` |
| **M2** | **Dual Serverpod 4 Containers & Isolated Postgres 16 DBs/Roles** | `#2` | `23:12` | `23:46` | `COMPLETE` | [PR #17](https://github.com/neiljaywarner/refuge-demo/pull/17), CodeRabbit triage + CI run `46113425141` |
| **M3** | **Neutral `demo.refugesite.com` Vhost Shell, Routing Proof & Privacy CI Gate** | `#5` | `23:46` | `23:52` | `COMPLETE` | [PR #18](https://github.com/neiljaywarner/refuge-demo/pull/18) (`3a9fef02`), CI run `46113938907` |
| **M4** | **Monorepo (`refuge_core`, `refuge_ui`, `apps/demo`) + Ratchet + BDD** | `#1` | `23:52` | `~00:04` | `IN-PROGRESS` | Pushing PR-A (`refuge_core` + ratchet); PR-B (`refuge_ui` + `apps/demo`) next |
| **M5** | **Fake Personas (`#8`), Nightly Reset (`#9`), Protected Mint (`#10`)** | `#8–#10` | `~00:04` | `~00:16` | `PENDING` | Waiting on `M4` |
| **M6** | **Nightly `pg_dump` + Restore Test (`#4`)** | `#4` | `~00:16` | `~00:21` | `PENDING` | Waiting on `M5` |
| **M7** | **Forgejo 15 LTS Private Pub Server (`pub.refugesite.com`) & Publish Packages** | `#15` | `~00:21` | `~00:29` | `PENDING` | Waiting on `M6` (CI tests live Docker Forgejo publish!) |
| **M8** | **`apps/bemademo` via Private Pub Packages + BEMA Theme & Vhost (`#7`, `#6`)** | `#7`, `#6` | `~00:29` | `~00:36` | `PENDING` | Waiting on `M7` (`#15`) |
| **M9** | **Live VPS Deployment (SSH Deploy), HTTPS Smoke & Tag `v0.0.1-spike`** | `#3,#5,#6,#15,#12` | `~00:36` | `~00:42` | `PENDING` | Live HTTPS verification after all code PRs merge |

---

## 5. Reverse-Chronological Activity Log (Newest First)

| Timestamp (CT) | Event | Status | Details & Proof |
| :--- | :--- | :---: | :--- |
| **`2026-11-27 23:52`** | **M3 Merged (`PR #18`, `Part of #5`) -> Pushing M4 PR-A (`#1`)** | `IN-PROGRESS` | Verified `caddy:2-alpine` vhost/no-cache/WASM routing + CI secret/PII/origin-IP firewall (`46113938907`); opening `#1` PR-A (`refuge_core` + ratchet). |
| **`2026-11-27 23:46`** | **M2 Verified & Merged (`PR #17`, `Closes #2`) -> Pushing M3 (`#5`)** | `COMPLETE` | Fixed CodeRabbit Major findings (`caddy` startup decoupling + `-p` isolated verifier project), CI `46113425141` green. |
| **`2026-11-27 23:25`** | **M1b Merged (`PR #16`, `Closes #14`) -> Pushing M2 (`#2`)** | `COMPLETE` | Squash-merged Wiki/ADRs/Glossary/`status.md`/`27novminirefugedemospike.md` onto `main`; verified `0` Dart errors on `server/refuge_demo_server`. |
| **`2026-11-27 23:23`** | **Roadmap Re-Sequenced: `bemademo` After `#15` Private Pub Registry** | `COMPLETE` | Created `#15`, added `ADR-010`, scheduled `apps/bemademo` (`#7`, `#6`) after Step 8/`#15`. |
| **`2026-11-27 23:18`** | **M1b Started: Repo Wiki, ADRs, Caddy Guide, Glossary & Root `status.md`** | `COMPLETE` | Added `status.md`, `27novminirefugedemospike.md`, and complete `docs/wiki/`. |
| **`2026-11-27 23:12`** | **M1 Merged: PR `#13` (`Part of #3`)** | `COMPLETE` | Squash-merged (`dd24e7c5`) after `infra-validate` CI passed (`46110941978`); posted proof on `#3` and `#12`. |
| **`2026-11-27 22:47`** | **Baseline Verified** | `COMPLETE` | VPS SSH key access, Porkbun `A` records (`demo`, `bemademo`), and public repo `neiljaywarner/refuge-demo` (`#1`–`#12`) verified live. |
