# Live Sprint Status (`status.md`)

> **Last Updated:** `2026-11-27 23:18 CT`
> **Repository:** [`neiljaywarner/refuge-demo`](https://github.com/neiljaywarner/refuge-demo) · **Epic:** `#12`
> **Master Execution Plan:** [`27novminirefugedemospike.md`](./27novminirefugedemospike.md)
> **Documentation & Wiki:** [`docs/wiki/Home.md`](./docs/wiki/Home.md) · [`README.md`](./README.md)

---

## 1. TL;DR

- **Goal:** Serve [`https://demo.refugesite.com`](https://demo.refugesite.com) (neutral Refuge demo) and [`https://bemademo.refugesite.com`](https://bemademo.refugesite.com) (unofficial BEMA dark/red palette skin, **zero BEMA logo/artwork**) backed by isolated Serverpod 4 containers + separate Postgres 16 databases & logins behind Caddy automatic HTTPS on an 8 GB RackNerd KVM VPS (Ubuntu 24.04).
- **Ticket Execution Order:** `#3 -> #2 -> #5 -> #6 -> #1 -> #8 -> #9 -> #10 -> #4 -> #7` *(plus `docs/wiki` + `status.md` PR)*.
- **Completed So Far:**
  - **PR [#13](https://github.com/neiljaywarner/refuge-demo/pull/13) (`Part of #3`) MERGED:** Added `.coderabbit.yaml`, `infra/.env.example`, WASM-safe `infra/Caddyfile`, idempotent `infra/scripts/bootstrap_vps.sh` + `deploy_stack.sh`, `docs/ops.md`, and `.github/workflows/ci.yml` (`infra-validate` green on run [`46110941978`](https://github.com/neiljaywarner/refuge-demo/actions/runs/46110941978)).
- **In Flight Right Now:**
  - **Docs & Wiki PR (`docs/wiki-adrs-glossary-and-status`):** Landing `status.md`, `27novminirefugedemospike.md`, `docs/wiki/` (Non-Technical Guide, Technical Architecture, Caddy vs. Nginx vs. Cloudflare, ADR-001–009, Glossary), and updated `README.md`.
  - **PR 2 (`Closes #2` — staged locally):** Fixing a 2-line `postgres` vs. `serverpod` import alias in `server/refuge_demo_server/lib/server.dart`, then running `dart analyze` + Docker Postgres 16 isolation CI (`verify_isolation.sh`).
- **Waiting On (Post-Code / Ask First):**
  - Live VPS `ssh refuge-vps` bootstrap & Caddy TLS verification runs cleanly at the end once all code PRs are green on `main`.
  - **Ask First items** (never auto-executed): Backblaze B2 / Cloudflare R2 bucket choice (`#4`), demo-only Stream Video credentials if live video calls are desired (`#10`), and written BEMA artwork permission (`#7`).

---

## 2. Executive Summary

| Track | State | Progress Summary |
| :--- | :---: | :--- |
| **Repo, CI & CodeRabbit Governance (`#12`)** | 🟢 | `neiljaywarner/refuge-demo` live; `.coderabbit.yaml` & `infra-validate` CI green on `main`. |
| **Documentation, Wiki, ADRs & Glossary** | 🟡 | Authoring full in-repo Wiki (`docs/wiki/`), `status.md`, and `27novminirefugedemospike.md` now. |
| **VPS Hosting & Caddy Config (`#3`)** | 🟡 | Scripts, Caddyfile, & ops guide merged in PR `#13`; waiting on final VPS deploy step. |
| **Per-App Isolation (`#2`)** | 🟡 | Serverpod 4 server + isolated PG 16 init/compose/test drafted; fixing Dart import alias before PR. |
| **Domain Vhosts & TLS (`#5`, `#6`)** | ⚪ | Porkbun `A` records live; Caddy vhosts merged; static fallbacks & live `curl` proof queued next. |
| **Monorepo App, Ratchet & BDD (`#1`)** | ⚪ | Queued after `#5`/`#6` (split into 2 clean `<= 10`-file PRs with `patrol_finders` BDD tests). |
| **Seed, Reset, Mint, Backups, BEMA (`#8,#9,#10,#4,#7`)** | ⚪ | Queued in exact ticket order right after `#1`. |

---

## 3. Active GitHub Issues Tracker

| Order | Issue | Scope | Status | Waiting On |
| :---: | :---: | :--- | :---: | :--- |
| **—** | `#12` | Epic: walking skeleton for `demo` and `bemademo` | `IN-PROGRESS` | Child issues `#1`–`#11` |
| **—** | `#11` | Manual setup steps for Neil (SSH + DNS done; vendor signups post-spike) | `PARTIAL` | B2/R2 pick (`#4`), Stream account (`#10`), BEMA logo reply (`#7`) |
| **—** | `#14` | Docs/Wiki/ADRs/Glossary/`status.md`/`27novminirefugedemospike.md` | `IN-PROGRESS` | CI pass & merge |
| **1** | `#3` | Host on RackNerd 8 GB VPS behind Caddy | `PR #13 MERGED` | Final live VPS deploy step |
| **2** | `#2` | Isolate apps: 1 Serverpod container & separate PG 16 DB/login per demo | `IN-PROGRESS` | Fix `pg` alias + Docker CI + CodeRabbit |
| **3–4** | `#5`, `#6` | Hostname vhosts, healthy fallback pages, TLS check | `PENDING` | `#2` |
| **5** | `#1` | Monorepo (`packages/`, `apps/demo`), coverage ratchet, BDD tests, CI | `PENDING` | `#5`, `#6` |
| **6** | `#8` | Seed fake personas & neutral/study content | `PENDING` | `#1` |
| **7** | `#9` | Transactional per-app nightly demo-reset job | `PENDING` | `#8` |
| **8** | `#10` | Protected & rate-limited demo token/mint endpoint | `PENDING` | `#1` *(Stream key waits on `ASK FIRST`)* |
| **9** | `#4` | Nightly `pg_dump` backups + verified scratch `pg_restore` | `PENDING` | `#2` *(off-box B2/R2 waits on `ASK FIRST`)* |
| **10** | `#7` | BEMA dark/red palette (`#222222`/`#DC2626`) + disclaimer, zero logo | `PENDING` | `#1` *(official artwork waits on BEMA reply)* |

---

## 4. Milestones & Mini-Milestones

| ID | Milestone / Mini-Milestone | Issues | Start | End / ETA | Status | Proof & Waiting On |
| :---: | :--- | :---: | :---: | :---: | :---: | :--- |
| **M1** | **VPS Bootstrap Scripts, Caddyfile & CI Gate** | `#3` | `23:08` | `23:12` | `COMPLETE` | [PR #13](https://github.com/neiljaywarner/refuge-demo/pull/13) (`dd24e7c5`), CI run `46110941978` |
| **M1b** | **In-Repo Wiki, 9 ADRs, Caddy Comparison, Glossary & Root Docs** | `docs` | `23:17` | `~23:21` | `IN-PROGRESS` | Creating PR now |
| **M2** | **Dual Serverpod 4 Containers & Isolated Postgres 16 DBs/Roles** | `#2` | `23:12` | `~23:27` | `IN-PROGRESS` | Resolving `postgres` import alias; Docker CI + CodeRabbit next |
| **M3** | **Caddy Hostname Vhosts & Live TLS Verification Prep** | `#5`, `#6` | `~23:27` | `~23:31` | `PENDING` | Waiting on `M2` |
| **M4** | **Monorepo Walking Skeleton (`refuge_core`, `refuge_ui`, `apps/demo`) + Ratchet + BDD** | `#1` | `~23:31` | `~23:41` | `PENDING` | Waiting on `M3` |
| **M5** | **Fake Personas (`#8`), Nightly Reset (`#9`), Protected Mint (`#10`)** | `#8–#10` | `~23:41` | `~23:52` | `PENDING` | Waiting on `M4` |
| **M6** | **Nightly `pg_dump` + Restore Test (`#4`) & BEMA Theme (`#7`)** | `#4`, `#7` | `~23:52` | `~00:00` | `PENDING` | Waiting on `M5` |
| **M7** | **Live VPS Deployment (`ssh refuge-vps`), HTTPS Smoke & Tag `v0.0.1-spike`** | `#3,#5,#6,#12` | `~00:00` | `~00:08` | `PENDING` | Single SSH deploy approval when parked |

---

## 5. Reverse-Chronological Activity Log (Newest First)

| Timestamp (CT) | Event | Status | Details & Proof |
| :--- | :--- | :---: | :--- |
| **`2026-11-27 23:18`** | **M1b Started: Repo Wiki, ADRs, Caddy Guide, Glossary & Root `status.md`** | `IN-PROGRESS` | Adding `status.md`, `27novminirefugedemospike.md`, and complete `docs/wiki/` (Non-Technical + Technical + Caddy vs. Nginx vs. Cloudflare + 9 ADRs + Glossary) directly to `main`. |
| **`2026-11-27 23:15`** | **M2 Prep: `serverpod 4.1.2` + `postgres 3.7.0` Resolved** | `IN-PROGRESS` | Drafted `infra/compose.yaml`, `infra/postgres/01-init-isolated-dbs.sh`, `verify_isolation.sh`, and `server/refuge_demo_server`; caught 2-line import collision via `dart analyze` before pushing. |
| **`2026-11-27 23:12`** | **M1 Merged: PR `#13` (`Part of #3`)** | `COMPLETE` | Squash-merged (`dd24e7c5`) after `infra-validate` CI passed (`bash -n`, `shellcheck`, secret check, `caddy:2-alpine caddy validate`); posted proof on `#3` and `#12`. |
| **`2026-11-27 22:47`** | **Baseline Verified** | `COMPLETE` | SSH key access (`ssh refuge-vps`), Porkbun `A` records (`demo`, `bemademo`), and public repo `neiljaywarner/refuge-demo` (`#1`–`#12`) verified live. |
