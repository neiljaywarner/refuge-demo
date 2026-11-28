# Refuge-demo status and progress

Snapshot: **2026-11-28 01:02 CT**. Update this file in place. Newest log line goes under **Log**, above older lines. Rules: `.cursor/rules/`. Plan: `docs/plans/cursor-takeover.md`.

## TLDR

**Grade C.** `https://demo.refugesite.com` serves the neutral Flutter shell. The page shows Northstar Maker Collective, the offline preview, Home, Feed, and Profile. bemademo is still the placeholder. Next bump is **C+** when seed, reset, and token tests are written.

Overnight window is 1:00am–9:00am CT. The authorized reboot is done. S1–S3 are done. #1 is closed. Next planned slice is S4 (backups, no bucket). A self-hosted PowerSync proof was requested after the shell could run. Do not reboot again, buy a bucket, touch DNS, or ship a BEMA logo. Do not change the root password, `ufw`, or `sshd`. Local schedule notes, still uncommitted: `clock_hours_plan.md`, `9:30am_check.md`, `1pm_resume.md`, `stretch_goals.md`.

`main` is `2419623`. Already merged: #13, #16–#24. Still open: backups, seed, reset, token mint, BEMA colors, Forgejo.

## Log

Newest first.

- **2026-11-28 01:02 CT** — S3 is live. The demo host HTML is the Flutter shell (`flutter_bootstrap.js`, title Northstar Maker Collective), not the waiting placeholder. A screenshot shows the maker collective, offline preview, and Home/Feed/Profile. The canvas does not expose those strings to the Maestro hierarchy, so the text assert failed and the screenshot is the proof. #24 merged and closed #1. bemademo is still the placeholder. Ratchet in CI is 97.44% vs baseline 85. — curl of the demo host and the screenshot. — S4 backups, no bucket.
- **2026-11-28 00:58 CT** — Corrected `stretch_goals.md`. The finished ceiling had put a PowerSync service on the do-not list and reduced it to a note after Forgejo. Neil wants the offline-first proof tonight: self-hosted, one table, one offline write, a second read. No cloud account. — `stretch_goals.md` item 1. — Serve the shell (S3), and keep the sync proof moving.
- **2026-11-28 00:56 CT** — S2 landed. Neutral shell (home, feed, profile) is on `main` as #22 (`82ff5fb`). `flutter test` 6 passed, `apps/demo/lib` line coverage 75/75, `flutter build web` succeeded. CI green. Live hosts still serve the placeholder until S3. — PR #22. — Publish the build on the demo host.
- **2026-11-28 00:51 CT** — S1 is up after the reboot. Compose healthy. Both hosts HTTP/2 200. `/status` ok for both flavors. Maestro web flow saw the placeholder pages (demo waiting line, bemademo not-affiliated line). Comments on #3, #5, and #6. PR #20 squash-merged as `f6d5c08`. Grade moves to C-. — `curl -fsSI` exit 0; Maestro run success. — S2 neutral Flutter shell.
- **2026-11-28 00:50 CT** — Wrote the 1:00am–9:00am clock, the 9:30am glance, and the 1:00pm resume. Grade D was the score before the TLS recheck. — `clock_hours_plan.md`, `9:30am_check.md`, `1pm_resume.md`. — S1 recheck after the reboot.
- **2026-11-28 00:45 CT** — Neil authorized the pending reboot. Flag was set (`linux-image-6.8.0-149-generic`, `linux-image-6.8.0-151-generic`, `linux-base`, `libc6`); apt/dpkg was not locked. Rebooted. SSH came back, uptime under a minute, reboot-required flag gone. `ufw`, `sshd`, and the root password were not changed. — `ssh refuge-vps` answered; no `/var/run/reboot-required`. — Recheck S1 (compose and both HTTPS hosts) after the boot.
- **2026-11-28 00:38 CT** — Go is given. Committing the overnight docs, then S1 on the VPS (pull, env mode 600, compose, curl). No reboot. — This handoff. — Squash-merge #20 if CI is green, then prove both HTTPS hosts.
- **2026-11-28 00:35 CT** — Neil overrode "do not merge." The agent squash-merges each green PR on this repo and continues. Other repos stay unmerged. — Rules, plan, handoff, and the Neon paste. — Next slice can start from updated `main`.
- **2026-11-28 00:34 CT** — Caffeinate 4 hours on Grok 4.7, not Composer 2.5. Landing target is S1 plus the neutral shell and a Maestro smoke. Super ($100) weekly pool size is unpublished (15x Plus, shared with Grok), so no honest percentage. — `gemini_4_neon.md` and `gemini_4_neon.txt`. — Neil can still override the model before sleep.
- **2026-11-28 00:32 CT** — `gemini_4_neon.txt` is the paste-ready pre-execution review: plan main points, then questions. Post-deploy proof is Maestro MCP on the live demo hosts and on `refugedemo.web.app` after Firebase Hosting. Coverage target is 98–100% line, with real-world and error-path reports kept separate. — File at repo root. — Neil pastes it and returns answers. Carbon file stays post-execution.
- **2026-11-28 00:27 CT** — Wrote `questions_for_carbon.md` for a short Gemini Carbon read-only review (P0–P2, answer in place). — File at repo root; no secrets. — Carbon reviews when scheduled; execution still waits for go on S1.
- **2026-11-28 00:24 CT** — Plan rule now forbids all PII, passwords, tokens, and other secrets, including values the CI scan would miss. Guardrail and status-log rules match. — `docs/plans/cursor-takeover.md` — Still waiting for go on S1.
- **2026-11-28 00:18 CT** — Wrote this handoff and always-on Cursor rules (status log, ticket-driven BDD, takeover guardrails). Plan pointer added. — Files on `docs/cursor-takeover-plan` / PR #20. — Wait for Neil to say go, then S1.
- **2026-11-28 00:17 CT** — Phase 1 plan committed. Twelve slices, one PR each, 10 files or fewer, each with a verify command. — https://github.com/neiljaywarner/refuge-demo/pull/20 — Execution not started.
- **2026-11-28 00:11 CT** — Takeover started. `git pull` on `~/dev/refuge-demo` was already `be11494`. Read wiki, ADRs, `infra/`, and issues #1, #3–#12, #15. — Local `main` matched `origin/main`. — Write the plan (done).

## WIP

- Clock files are still local and uncommitted: `clock_hours_plan.md`, `9:30am_check.md`, `1pm_resume.md`, `stretch_goals.md`.
- S1–S3 are done. Demo host serves the neutral shell. bemademo is still the placeholder. #1 is closed.
- Next planned slice is S4: nightly `pg_dump`, a scratch restore, and an off-box stub that does not buy a bucket. Part of #4.
- Server on `main` exposes `GET /status` and `GET /api/v1/snapshot`. `packages/refuge_ui` does not exist yet.

## Waiting

- S4 PR, then squash-merge on this repo only. Do not merge any other repo.
- VPS reboot is done (00:45 CT). SSH is back. Do not change the root password, `ufw`, or `sshd`.
- Off-box backup store: B2 or R2, undecided. S4 stubs the upload and does not buy a bucket.
- BEMA logo permission on #7. S8 and S9 ship colors and a not-affiliated footer only.
- A demo-only Stream key, only if live video is wanted. S7 works with empty `DEMO_STREAM_*`.
- Forgejo admin token stays on the VPS in `.env`. Never print it. S12 stops if pub get needs a token that cannot be supplied without printing it.

## Summary

Public MIT repo `neiljaywarner/refuge-demo`. Two hostnames on the existing RackNerd VPS: `demo.refugesite.com` (neutral) and `bemademo.refugesite.com` (BEMA colors later). `pub.refugesite.com` is for Forgejo. DNS A records for those names, plus the Auxano names, already point at the VPS. Auxano work stays in the private repo.

Slice order for the next model:

| Slice | Work | Issue | Verify |
| --- | --- | --- | --- |
| S1 | Go live: `ssh refuge-vps`, pull, `.env` mode 600, `docker compose up -d`, curl both sites | #5 #6 #3 | `curl -fsSI` both HTTPS URLs |
| S2 | Neutral Flutter shell | Part of #1 | `flutter test` and `flutter build web` in `apps/demo` |
| S3 | Serve that build on demo; CI runs the ratchet | Closes #1 | routing script, then live curl shows the shell |
| S4 | Nightly `pg_dump` and a scratch restore; off-box stub | Part of #4 | `verify_backup_restore.sh` |
| S5 | Fake personas, idempotent seed | Closes #8 | `verify_seed.sh` |
| S6 | Per-app transactional reset | Closes #9 | `verify_reset.sh` |
| S7 | Persona token mint, 401/200/429/403 | Closes #10 | `dart test test/token_route_test.dart` |
| S8 | `refuge_ui` color tokens | Part of #7 | `dart test packages/refuge_ui` |
| S9 | `apps/bemademo` colors and disclaimer, no logo | Part of #7 | `flutter test` and `flutter build web` |
| S10 | Forgejo 15 vhost | Part of #15 | `caddy validate` |
| S11 | Publish `refuge_core` and `refuge_ui` | Closes #15 | CI Pub HTTP 200 |
| S12 | Point bemademo at the registry | Part of #15 | `flutter pub get` and `flutter test` |

After each slice, post three lines (shipped, proof, next), prepend them here, squash-merge the green PR, and continue.

## Milestones

Times are America/Chicago. End is blank while the milestone is in progress.

| ID | Milestone | Start | End | State |
| --- | --- | --- | --- | --- |
| M1 | VPS bootstrap, Caddyfile, infra CI (PR #13, part of #3) | 2026-11-27 23:08 | 2026-11-27 23:12 | Done |
| M1b | Wiki, ADRs, glossary (PR #16, closes #14) | 2026-11-27 23:17 | 2026-11-27 23:25 | Done |
| M2 | Dual Serverpod containers and isolated Postgres (PR #17, closes #2) | 2026-11-27 23:12 | 2026-11-27 23:46 | Done |
| M3 | Demo vhost fallback, routing proof, privacy CI (PR #18, part of #5) | 2026-11-27 23:46 | 2026-11-27 23:52 | Done |
| M4a | Workspace, coverage ratchet, `refuge_core` 0.1.0 (PR #19, part of #1) | 2026-11-27 23:52 | 2026-11-28 00:05 | Done on `main` (`be11494`) |
| M4b | Plan the remaining slices (PR #20) | 2026-11-28 00:11 | 2026-11-28 00:42 | Squash-merged (`f6d5c08`) |
| M4c | Handoff file and Cursor rules | 2026-11-28 00:18 | 2026-11-28 00:42 | On `main` with #20 |
| S1 | Live TLS for demo and bemademo | 2026-11-28 00:38 | 2026-11-28 00:47 | Done. HTTP/2 200 both hosts. Placeholder HTML. |
| S2 | Neutral Flutter shell on main (#22) | 2026-11-28 00:47 | 2026-11-28 00:56 | Done. Not served on the host yet. |
| S3 | Serve the shell on the demo host (#24, closes #1) | 2026-11-28 00:56 | 2026-11-28 01:02 | Done. Live demo host shows the shell. |
| S4 | Backups and restore test | | | Waiting |
| S5–S7 | Seed, reset, protected token | | | Waiting |
| S8–S9 | BEMA colors, no logo | | | Waiting |
| S10–S12 | Forgejo pub registry, then bemademo consumes it | | | Waiting |

## FAQ

**Is it safe to switch to Composer 2.5 slow?** Mechanical slices only. Keep SSH, secrets, Firebase, and merges on Grok. Point any model at this file and `.cursor/rules/` first.

**What if the new model only sees `main`?** The plan and this file are on `main` as of #20 (`f6d5c08`).

**Can it start S1 immediately?** S1 is done. Both HTTPS hosts returned HTTP/2 200 after the reboot. `.env` stayed mode 600 and was not printed.

**What is already done?** Hosting scripts, wiki, per-app databases, fallback HTML, `refuge_core`, live TLS, and the neutral shell served on the demo host (#22, #24). bemademo is still the placeholder. Do not redo PRs #13 and #16–#24.

**Where does BDD fit?** New behavior gets a Gherkin scenario and a `patrolWidgetTest` or a verify script in the same PR as the code. Ticket number goes in the commit.

**Why is bemademo after Forgejo in the ADRs but before it here?** Neil reordered the takeover: colors first (path dependency), registry in S10–S11, switch bemademo to the registry in S12.

**What about Auxano?** Not in this repo. Private repo `neiljaywarner/auxano-guild-poc`, issues #66 and #67.

## Troubleshooting

**`git pull` says already up to date but the plan file is missing.** Pull `main`. The plan landed in #20 (`f6d5c08`).

**CI fails the secret / origin-IP grep.** Remove the VPS address, email addresses, and home-directory paths from the diff. Issue text on GitHub can mention the public IP; this repo's files cannot.

**`docker compose up` exits on a missing variable.** `/opt/refuge-demo/.env` is missing or a required key is empty. Create it on the VPS from `infra/.env.example` with generated values. Do not print the file. Do not commit it.

**HTTPS curl fails certificate checks.** Confirm the Caddy container is running and ports 80 and 443 answer. Read `docker compose logs caddy`. Do not change `ufw` or `sshd`. If the box wants a reboot, stop and ask Neil.

**Coverage ratchet fails.** Add tests or drop untested lines. Do not lower `.coverage_baseline`. Do not set a 100% gate. The CI job on `main` runs `dart test` for `refuge_core` and does not yet invoke the ratchet; S3 wires the ratchet in without a 100% gate.

**A slice grows past 10 files.** Split it. Do not land the oversized PR.

**Next model edits DNS, adds a logo, or merges a repo other than this one.** Stop. Merging a green PR on `neiljaywarner/refuge-demo` is expected.
