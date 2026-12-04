# 3 Dec status

## TLDR
Grade **B**. M0a is merged. Agent 1 is landing M0b on PR #106 (format plus the valid CodeRabbit notes) and appending `pub.refugesite.com` on the VPS; squash-merge waits on 5/5 CI. PR #96 had no textual conflicts and was behind `main` (last red check was a Maven 429); `origin/main` is merged there and the PR stays open. Agent 2 is implementing #47/#48. Agent 3 has not created `refuge-powersync-demo`. Next ship is #106 once CI is green, about 20 minutes after the push.

## Now
- Grade: B — `demo.refugesite.com` is live with one space; #47/#48 and the package publish are not done
- Last updated: 2026-12-03T23:46:00-06:00
- WIP: privacy-gate fix on PR #106; Forgejo is up at `pub.refugesite.com` (health 200); package publish not finished; PR #96 CI running
- Waiting on: CI for #106 and #96, then the live package publish
- ETA: ~20m for #106 5/5 after this push, then squash-merge
- Start: 2026-12-03T23:34:00-06:00
- End: in progress

## Next 3 mini-milestones
1. Squash-merge PR #106 when CI is 5/5 (`Closes #15`).
2. Publish `refuge_core` and `refuge_ui` on `pub.refugesite.com` after a Caddy append, with `demo.refugesite.com` still HTTP 200 and `/sync/stream` still 401.
3. Get PR #96 CI green after the `main` merge. Do not merge #96, #90, or #93.

## Tracks
### M0b / #96 (Agent 1)
- Grade: B (M0a done; M0b not merged; live registry not published yet)
- WIP: `tool/forgejo_pub_cli.dart` formatted; publish path accepts an existing version; token uses a temporary `PUB_CACHE`; duplicate detection ignores generic upload failures; missing `publish_to` is inserted; verify checks every package for 401 and 200; first-admin bootstrap documented
- Waiting on: CI on https://github.com/neiljaywarner/refuge-demo/pull/106
- ETA: ~20m to 5/5, then squash-merge
- Start: 2026-12-03T23:34:00-06:00
- End: in progress
- Last updated: 2026-12-03T23:46:00-06:00
- Files / PRs: PR #106 (8 files with this status note). PR #96 https://github.com/neiljaywarner/refuge-demo/pull/96 — no conflict markers; merge commit brings in `main` (`730231c` and dartdoc `#105`); not merged
- CI: first push of this note failed `infra-validate` because a local checkout path matched the privacy gate. That path is removed in the follow-up. VPS: Caddy backup `Caddyfile.bak.20261204054324`, pub vhost appended, Forgejo 15 healthy, `https://pub.refugesite.com/api/healthz` is 200, `https://demo.refugesite.com/` stayed 200. `GET /sync/stream` stayed 404 (PowerSync `PSYNC_S2002`), which was already the baseline before the append. #96 `packages-and-ratchet` previously failed on Maven HTTP 429; a fresh run is in progress. Do not merge #96.

### Demo grade #47 / #48 (Composer)
- **Grade:** B (B+ pending both features + CI)
- **WIP:** `#47` branch `feat/47-workshop-notes-people`
- **Waiting on:** —
- **ETA:** first PR ~20m after local tests pass
- **Start:** 2026-12-03T23:36:00-06:00
- **End:** —
- **Last updated:** 2026-12-03T23:40:00-06:00
- **PR URLs:** (pending)
- **CI:** (pending)

### refuge-powersync-demo M1–M5 (Agent 3)
Owned by Agent 3. Public MIT repo **does not exist yet**. **M1a**–**M5** queued after **M0b** live publish. Zero Supabase, zero MongoDB; Postgres-backed PowerSync OE + pure-Dart gateway per issue **#101** blueprint.

## Demo Grades & % Complete

| Demo / Track | Current Grade | Target | % Complete | What's Left |
| :--- | :---: | :---: | :---: | :--- |
| **`demo.refugesite.com`** | **B** | **B+** | **~72%** | **#47** second space + 3 people; **#48** DM reload; deploy + Maestro proof |
| **`pub.refugesite.com` (`#15`)** | M0a done / M0b WIP | A | 75% | PR #106 CI, squash-merge, VPS append, publish `refuge_core` + `refuge_ui` |
| **`refuge-powersync-demo`** | Pre-M1 | A | 0% | Agent 3: M1–M5 |
| **`salesdemo.refugesite.com`** | B- | B+ | 65% | Pricing copy + PR #6 threads |
