# Refuge-demo status and progress

Snapshot: **2026-11-28 00:18 CT**. Update this file in place. Newest log line goes under **Log**, above older lines. Rules: `.cursor/rules/`. Plan: `docs/plans/cursor-takeover.md`. PR: https://github.com/neiljaywarner/refuge-demo/pull/20

## TLDR

Phase 1 (the slice plan) is committed and open as PR **#20**. Execution has not started. Switching to Composer 2.5 (non-fast) is safe once that model reads this file and `.cursor/rules/` before editing. It should wait for Neil to say go, then run **S1** only. Neil merges. Do not merge, reboot, buy a bucket, touch DNS, or ship a BEMA logo.

`main` is `be11494`. Already merged: #13 (hosting), #16 (wiki), #17 (isolation), #18 (fallback pages), #19 (`refuge_core` and the coverage ratchet at 85). Still open: live TLS, Flutter web client, backups, seed, reset, token mint, BEMA colors, Forgejo.

## Log

Newest first.

- **2026-11-28 00:18 CT** — Wrote this handoff and always-on Cursor rules (status log, ticket-driven BDD, takeover guardrails). Plan pointer added. — Files on `docs/cursor-takeover-plan` / PR #20. — Wait for Neil to say go, then S1.
- **2026-11-28 00:17 CT** — Phase 1 plan committed. Twelve slices, one PR each, 10 files or fewer, each with a verify command. — https://github.com/neiljaywarner/refuge-demo/pull/20 — Execution not started.
- **2026-11-28 00:11 CT** — Takeover started. `git pull` on `~/dev/refuge-demo` was already `be11494`. Read wiki, ADRs, `infra/`, and issues #1, #3–#12, #15. — Local `main` matched `origin/main`. — Write the plan (done).

## WIP

- PR #20 (`docs/cursor-takeover-plan`): plan, this status file, and `.cursor/rules/`. Unmerged.
- No execution slice is in progress. S1 (VPS `docker compose up` and TLS curl) has not been run.
- Server on `main` already exposes `GET /status` and `GET /api/v1/snapshot`. `packages/refuge_ui` and `apps/` are not created yet.

## Waiting

- Neil says **go** before S1. Phase 1 was a stop-and-show.
- Neil merges #20, then each later slice. Agents do not merge.
- VPS reboot is pending. Ask before rebooting. Do not change root password, `ufw`, or `sshd`.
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

After each slice, post three lines (shipped, proof, next), prepend them here, and stop for the merge.

## Milestones

Times are America/Chicago. End is blank while the milestone is in progress.

| ID | Milestone | Start | End | State |
| --- | --- | --- | --- | --- |
| M1 | VPS bootstrap, Caddyfile, infra CI (PR #13, part of #3) | 2026-11-27 23:08 | 2026-11-27 23:12 | Done |
| M1b | Wiki, ADRs, glossary (PR #16, closes #14) | 2026-11-27 23:17 | 2026-11-27 23:25 | Done |
| M2 | Dual Serverpod containers and isolated Postgres (PR #17, closes #2) | 2026-11-27 23:12 | 2026-11-27 23:46 | Done |
| M3 | Demo vhost fallback, routing proof, privacy CI (PR #18, part of #5) | 2026-11-27 23:46 | 2026-11-27 23:52 | Done |
| M4a | Workspace, coverage ratchet, `refuge_core` 0.1.0 (PR #19, part of #1) | 2026-11-27 23:52 | 2026-11-28 00:05 | Done on `main` (`be11494`) |
| M4b | Plan the remaining slices (PR #20) | 2026-11-28 00:11 | 2026-11-28 00:17 | PR open, unmerged |
| M4c | Handoff file and Cursor rules for Composer 2.5 | 2026-11-28 00:18 | 2026-11-28 00:18 | This file |
| S1 | Live TLS for demo and bemademo | | | Waiting for go |
| S2–S3 | Flutter walking skeleton served on demo | | | Waiting on S1 and merges |
| S4 | Backups and restore test | | | Waiting |
| S5–S7 | Seed, reset, protected token | | | Waiting |
| S8–S9 | BEMA colors, no logo | | | Waiting |
| S10–S12 | Forgejo pub registry, then bemademo consumes it | | | Waiting |

## FAQ

**Is it safe to switch to Composer 2.5 slow?** Yes. Use the non-fast Composer 2.5. Point it at this repo and tell it to read this file and `.cursor/rules/` first. PR #20 is the branch that contains the plan. S1 has not been approved yet.

**What if the new model only sees `main`?** The plan and this file live on `docs/cursor-takeover-plan` until #20 merges. Check out that branch or merge #20 before coding.

**Can it start S1 immediately?** Only after Neil says go. S1 is SSH, `git pull`, confirm `.env` exists (`chmod 600`, never print it), `docker compose up -d`, then `curl -fsSI` both public HTTPS URLs, then comments on #5 and #6.

**What is already done?** Hosting scripts, wiki, per-app databases, fallback HTML, and `refuge_core`. Do not redo PRs #13 and #16–#19.

**Where does BDD fit?** New behavior gets a Gherkin scenario and a `patrolWidgetTest` or a verify script in the same PR as the code. Ticket number goes in the commit.

**Why is bemademo after Forgejo in the ADRs but before it here?** Neil reordered the takeover: colors first (path dependency), registry in S10–S11, switch bemademo to the registry in S12.

**What about Auxano?** Not in this repo. Private repo `neiljaywarner/auxano-guild-poc`, issues #66 and #67.

## Troubleshooting

**`git pull` says already up to date but the plan file is missing.** You are on `main`. The plan is on `docs/cursor-takeover-plan` (PR #20).

**CI fails the secret / origin-IP grep.** Remove the VPS address, email addresses, and home-directory paths from the diff. Issue text on GitHub can mention the public IP; this repo's files cannot.

**`docker compose up` exits on a missing variable.** `/opt/refuge-demo/.env` is missing or a required key is empty. Create it on the VPS from `infra/.env.example` with generated values. Do not print the file. Do not commit it.

**HTTPS curl fails certificate checks.** Confirm the Caddy container is running and ports 80 and 443 answer. Read `docker compose logs caddy`. Do not change `ufw` or `sshd`. If the box wants a reboot, stop and ask Neil.

**Coverage ratchet fails.** Add tests or drop untested lines. Do not lower `.coverage_baseline`. Do not set a 100% gate. The CI job on `main` runs `dart test` for `refuge_core` and does not yet invoke the ratchet; S3 wires the ratchet in without a 100% gate.

**A slice grows past 10 files.** Split it. Do not land the oversized PR.

**Next model tries to merge, edit DNS, or add a logo.** Stop. Those are waiting on Neil.
