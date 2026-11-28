# Live Sprint Status (`status.md`)

> **Last Updated:** `2026-11-27 23:23 CT`
> **Repository:** [`neiljaywarner/refuge-demo`](https://github.com/neiljaywarner/refuge-demo) · **Epic:** `#12`
> **Master Execution Plan:** [`27novminirefugedemospike.md`](./27novminirefugedemospike.md)
> **Documentation & Wiki:** [`docs/wiki/Home.md`](./docs/wiki/Home.md) · [`README.md`](./README.md)

---

## 1. TL;DR

- **Goal:** Serve [`https://demo.refugesite.com`](https://demo.refugesite.com) (neutral Refuge demo) first, stand up our private **Forgejo 15 LTS `pub.dev` registry (`https://pub.refugesite.com`)** to publish `refuge_core` & `refuge_ui`, and then ship [`https://bemademo.refugesite.com`](https://bemademo.refugesite.com) (unofficial BEMA dark/red palette skin, **zero BEMA logo/artwork**) consuming those published packages!
- **Ticket Execution Order:** `#3 -> #14 -> #2 -> #5 -> #1 -> #8 -> #9 -> #10 -> #4 -> #15 (Private Pub Server) -> #7 & #6 (bemademo via Private Pub)` -> Live VPS Deploy.
- **Completed So Far:**
  - **PR [#13](https://github.com/neiljaywarner/refuge-demo/pull/13) (`Part of #3`) MERGED:** Added `.coderabbit.yaml`, `infra/.env.example`, WASM-safe `infra/Caddyfile`, idempotent `infra/scripts/bootstrap_vps.sh` + `deploy_stack.sh`, `docs/ops.md`, and `.github/workflows/ci.yml` (`infra-validate` green on run [`46110941978`](https://github.com/neiljaywarner/refuge-demo/actions/runs/46110941978)).
- **In Flight Right Now:**
  - **Docs & Wiki PR (`docs/wiki-adrs-glossary-and-status`):** Landing `status.md`, `27novminirefugedemospike.md`, `docs/wiki/` (Non-Technical Guide, Technical Architecture, Caddy vs. Nginx vs. Cloudflare, ADR-001–010, Glossary), and updated `README.md`.
  - **PR 2 (`Closes #2` — `dart:analyze_files` = 0 errors!):** Ready to push right after `#14` merges.
- **Waiting On (Post-Code / Ask First):**
  - Live VPS `ssh refuge-vps` bootstrap & Caddy TLS verification runs cleanly at the end once all code PRs are green on `main`.
  - **Ask First items** (never auto-executed): Backblaze B2 / Cloudflare R2 bucket choice (`#4`), demo-only Stream Video credentials if live video calls are desired (`#10`), and written BEMA artwork permission (`#7`).

---

## 2. Executive Summary

| Track | State | Progress Summary |
| :--- | :---: | :--- |
| **Repo, CI & CodeRabbit Governance (`#12`)** | 🟢 | `neiljaywarner/refuge-demo` live; `.coderabbit.yaml` & `infra-validate` CI green on `main`. |
| **Documentation, Wiki, ADRs & Glossary (`#14`)** | 🟡 | Publishing full in-repo Wiki (`docs/wiki/`), `status.md`, and `27novminirefugedemospike.md` now. |
| **VPS Hosting & Caddy Config (`#3`)** | 🟡 | Scripts, Caddyfile, & ops guide merged in PR `#13`; waiting on final VPS deploy step. |
| **Per-App Isolation (`#2`)** | 🟡 | Serverpod 4 server + isolated PG 16 init/compose/test verified `0` Dart analyzer errors; pushing next. |
| **Neutral `demo.refugesite.com` (`#5`, `#1`, `#8–#10`, `#4`)** | ⚪ | Queued in exact ticket order before Forgejo & `bemademo`. |
| **Private Pub Registry (`#15`) & `bemademo` (`#7`, `#6`)** | ⚪ | `bemademo` builds AFTER `#4` + `#15`, consuming published `refuge_core` & `refuge_ui`. |

---

## 3. Active GitHub Issues Tracker

| Order | Issue | Scope | Status | Waiting On |
| :---: | :---: | :--- | :---: | :--- |
| **—** | `#12` | Epic: walking skeleton for `demo` and `bemademo` | `IN-PROGRESS` | Child issues `#1`–`#15` |
| **—** | `#11` | Manual setup steps for Neil (SSH + DNS done; vendor signups post-spike) | `PARTIAL` | B2/R2 pick (`#4`), Stream account (`#10`), BEMA logo reply (`#7`) |
| **—** | `#14` | Docs/Wiki/ADRs/Glossary/`status.md`/`27novminirefugedemospike.md` | `IN-PROGRESS` | CI pass & merge |
| **1** | `#3` | Host on RackNerd 8 GB VPS behind Caddy | `PR #13 MERGED` | Final live VPS deploy step |
| **2** | `#2` | Isolate apps: 1 Serverpod container & separate PG 16 DB/login per demo | `IN-PROGRESS` | Docker CI + CodeRabbit |
| **3** | `#5` | `demo.refugesite.com` vhost, fallback HTML & TLS verification | `PENDING` | `#2` |
| **4** | `#1` | Monorepo (`packages/refuge_core`, `packages/refuge_ui`, neutral `apps/demo`), coverage ratchet, BDD tests, CI | `PENDING` | `#5` |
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
| **M1b** | **In-Repo Wiki, 10 ADRs, Caddy Comparison, Glossary & Root Docs** | `#14` | `23:17` | `~23:25` | `IN-PROGRESS` | Opening PR now |
| **M2** | **Dual Serverpod 4 Containers & Isolated Postgres 16 DBs/Roles** | `#2` | `23:12` | `~23:30` | `IN-PROGRESS` | `dart:analyze_files` = 0 errors; Docker CI + CodeRabbit next |
| **M3** | **Neutral `demo.refugesite.com` Vhost Shell & TLS Script** | `#5` | `~23:30` | `~23:33` | `PENDING` | Waiting on `M2` |
| **M4** | **Monorepo (`refuge_core`, `refuge_ui`, `apps/demo`) + Ratchet + BDD** | `#1` | `~23:33` | `~23:43` | `PENDING` | Waiting on `M3` |
| **M5** | **Fake Personas (`#8`), Nightly Reset (`#9`), Protected Mint (`#10`)** | `#8–#10` | `~23:43` | `~23:53` | `PENDING` | Waiting on `M4` |
| **M6** | **Nightly `pg_dump` + Restore Test (`#4`)** | `#4` | `~23:53` | `~23:57` | `PENDING` | Waiting on `M5` |
| **M7** | **Forgejo 15 LTS Private Pub Server (`pub.refugesite.com`) & Publish Packages** | `#15` | `~23:57` | `~00:05` | `PENDING` | Waiting on `M6` (CI tests live Docker Forgejo publish!) |
| **M8** | **`apps/bemademo` via Private Pub Packages + BEMA Theme & Vhost (`#7`, `#6`)** | `#7`, `#6` | `~00:05` | `~00:12` | `PENDING` | Waiting on `M7` (`#15`) |
| **M9** | **Live VPS Deployment (`ssh refuge-vps`), HTTPS Smoke & Tag `v0.0.1-spike`** | `#3,#5,#6,#15,#12` | `~00:12` | `~00:19` | `PENDING` | Single SSH deploy approval when parked |

---

## 5. Reverse-Chronological Activity Log (Newest First)

| Timestamp (CT) | Event | Status | Details & Proof |
| :--- | :--- | :---: | :--- |
| **`2026-11-27 23:23`** | **Roadmap Re-Sequenced: `bemademo` After `#15` Private Pub Registry + `M2` Analyzer Green** | `IN-PROGRESS` | Created `#15`, added `ADR-010` to `docs/wiki/ADRs.md`, scheduled `apps/bemademo` (`#7`, `#6`) after Step 8/`#15` (`pub.refugesite.com`), and verified `dart:analyze_files` = `No errors` on `server/refuge_demo_server`. |
| **`2026-11-27 23:18`** | **M1b Started: Repo Wiki, ADRs, Caddy Guide, Glossary & Root `status.md`** | `IN-PROGRESS` | Adding `status.md`, `27novminirefugedemospike.md`, and complete `docs/wiki/` directly to `main`. |
| **`2026-11-27 23:12`** | **M1 Merged: PR `#13` (`Part of #3`)** | `COMPLETE` | Squash-merged (`dd24e7c5`) after `infra-validate` CI passed (`46110941978`); posted proof on `#3` and `#12`. |
| **`2026-11-27 22:47`** | **Baseline Verified** | `COMPLETE` | SSH key access (`ssh refuge-vps`), Porkbun `A` records (`demo`, `bemademo`), and public repo `neiljaywarner/refuge-demo` (`#1`–`#12`) verified live. |
