# Clock plan, 1:00am–9:00am CT

Also open: [9:30am_check.md](9:30am_check.md) · [1pm_resume.md](1pm_resume.md) · [stretch_goals.md](stretch_goals.md) · [28nov_1218am_status_and_progress.md](28nov_1218am_status_and_progress.md) · [status.md](status.md)

Saturday 28 Nov 2026. America/Chicago.

## Actual

Written from the handoff log at 2026-11-28 01:15 CT. Hours run in time order. An hour that has not started says not yet.

### 12:00–1:00

Takeover notes, the twelve-slice plan (PR #20), the handoff, and the Cursor rules were written. The secret rule was tightened. Carbon and Neon review notes were written. The 00:34 log recorded a 4-hour caffeinate and a landing target of S1, the neutral shell, and a Maestro smoke. Neil overrode the hold on merges for this repo only. Go for S1 was given at 00:38. At 00:45 Neil authorized the pending kernel reboot. SSH came back, the reboot-required flag was cleared, and there was no second reboot. At 00:50 the clock, the 9:30 check, and the 1pm resume were written. Grade before the TLS recheck was D. At 00:51 S1 was live: compose healthy, both hosts HTTP/2 200, Maestro saw the placeholder pages, status comments went on #3, #5, and #6, PR #20 was squash-merged as `f6d5c08`, and the grade moved to C-. At 00:56 S2 landed: the neutral shell merged as PR #22 on `main` at `82ff5fb`, `flutter test` passed 6 tests, and the live hosts still served the placeholder. At 00:58 the stretch goals were corrected so a self-hosted PowerSync proof is in this night's window.

### 1:00–2:00

About 01:02 S3 went live. `demo.refugesite.com` serves the Flutter shell. The Maestro text assert failed because the canvas hides strings. A screenshot showed Home, Feed, Profile, and the maker collective. #24 merged and closed #1. bemademo is still the placeholder. Grade C. The coverage ratchet is 97.44% against baseline 85, and the baseline was not lowered. After 01:00 the night target became a neutral community feed, then self-hosted PowerSync on the RackNerd box, then tests, aiming at an A- (open a space, post, send a direct message, reload). No courses, no billing, no video. Production stays untouched. A questions file is gitignored. At 01:03 the B+ bar and the Friday-night summary were written. At 01:04 that night order was written into the clock and the stretch goals. At 01:10 an issue search found no confident in-scope issue, so no second code change. At 01:12 the handoff recorded the A- morning target and the night order. At 01:13 Appendix AV and Appendix M were appended to `status.md`. Marionette is not connected. At 01:14 the sales-page cutoff in the notes moved to 9:45am CT. It still waits until the live demo can do a space, a post, a direct message, and a reload, and until the sales host resolves. Neil registers it. DNS was not added. Do not deploy until it resolves. At 01:14 no caffeinate process was running, so an 8-hour caffeinate was started. At 01:15 this Actual section was added. At 01:18 the shell-tied process had exited. The 8-hour caffeinate still running is pid 24236, detached from the shell. At 01:16 #34 opened for the self-hosted PowerSync proof. At 01:21 the live proof printed `powersync round ok`. Postgres was recreated once so logical replication could start. The data volume stayed. Caddy and both app servers stayed up. Later review notes added a 1GB replication-slot WAL cap. Postgres was not recreated for that cap. At about 01:52 the proof squash-merged as #35 (`77ab381`) and #34 closed. Grade still C. The stack stayed up.

### 2:00–3:00

#42 opened at 02:02. The live home at that moment painted "Loading the maker collective", then an offline shell with a call and a host. GET /api/v1/snapshot was an empty demo payload. A failing widget test was written first. The home now shows one space and one post without waiting on that request. `flutter test` in `apps/demo` passed 8 tests. PR #43 opened. CI on that commit passed, including the PowerSync proof. CodeRabbit was rate limited at 02:05 and did not review. Grade still C. The stack stayed up.

### 3:00–4:00

The static web publish for #43 was waiting on approval. No second slice started. The stack stayed up. Postgres was not recreated. The 1GB replication-slot WAL cap stayed in place.

### 4:00–5:00

Still waiting on that publish. No DNS edits, no reboot, no bucket.

### 5:00–6:00

Still waiting on that publish. Direct messages did not start.

### 6:00–7:00

Still waiting on that publish. The PowerSync container stayed healthy.

### 7:00–8:00

Still waiting on that publish. No production change.

### 8:00–9:00

The neutral web build was copied onto the demo host. Containers were not recreated. #43 was still open.

### 9:00–10:00

At 09:13 a reload of the demo home showed Show & Tell and "Quiet workspace setup for weekend electronics projects" on the first paint. Grade stays C. A- still needs a new post, a direct message, and a reload of those rows. CodeRabbit reviewed #43 and left two notes. Those notes are applied in this hour.

## Earlier plan

The text below is the earlier plan. It is the original floor. It is not a record of what happened.

Correction, 2026-11-28 01:04 CT. The night target, in order: a fantastic neutral demo at `demo.refugesite.com` (a generic community feed of channels and messages for Northstar Maker Collective, Discord-like in structure only, no Discord branding or assets, and no features specific to the private production app); self-hosted PowerSync on the RackNerd box as the sync for that feed (no cloud, no purchase); strong automated tests, with real-world and error-path coverage kept separate, and without lowering the 85 baseline. Only if that demo is genuinely in good shape before 9:45am CT: a Flutter web sales page for `salesdemo.refugesite.com`. Neil will register the name. Do not add DNS. Do not deploy until it resolves. A v2 of the private dev site stays a later ceiling. Do not copy that source into this repo. belongv2demo is not in the DNS notes. The hour table below is the earlier floor.

**If the shell is up, PowerSync moves ahead of Forgejo and ahead of Firebase.** One small published table, a persona session or a no-auth demo token, and one sync round. Do not rip out TLS, the shell, or Maestro to start it. The 8:15 discovery quarter can become that proof. ADR-005 still records the deferral for the first skeleton. Neil overrode that for this window. The bar is [demo-Readiness.md](demo-Readiness.md).

This eight-hour block takes the public demo from a visitor who cannot use a live app, to a valid certificate on both hosts, to a neutral Flutter shell a Maestro smoke can open, and then to seed, reset, and protected-token tests. The grade path is **D → C-** (valid TLS) **→ C** (Northstar Maker Collective shell plus Maestro) **→ C+** (seed, reset, and token tests written; a complex merge may still be waiting on CodeRabbit). A public curl around 00:50 CT already got HTTP/2 200 and a valid certificate from `demo.refugesite.com` and `bemademo.refugesite.com`. As of 01:04 CT the demo host serves the Flutter shell and the grade is **C**. bemademo is still the placeholder. Complex pull requests on `neiljaywarner/refuge-demo` get a CodeRabbit review before squash-merge. Coding and tests continue during that wait. The wait is the merge only. Typo-only docs may merge without a review. Do not merge any other repo. Do not force-push. Reboot only if the flag was set; do not reboot again. The 00:45 handoff records that the flag was set and the box was already rebooted. This window does not include Forgejo, a new hostname, DNS edits, a bucket purchase, a BEMA logo, or a change to the Belong production site. PowerSync is in this window: a self-hosted service on the RackNerd box, in this repo's compose, against the demo Postgres. No PowerSync Cloud account and no purchase. ADR-005 deferred it for the first skeleton; Neil overrode that. Firebase is not on this clock. If a slice needs auth, it is email/password on the non-production demo project only. Do not touch the Selah project or the Belong production Firebase project. Do not commit API keys. `stretch_goals.md` is a ceiling for after the clock slice in progress is green. This file stays the floor.

If both hosts still present a valid certificate at 1:00, confirm it, post any missing status comments, and start the shell. Do not rebuild boot. If TLS is still blocked at 2:00am, keep fixing boot. Every later quarter slides by that delay. Drop the 8:00 discovery block first. Do not skip ahead to Forgejo. A CodeRabbit wait slides the merge line only.

## By hour

| Hour | Intent | Done when |
| --- | --- | --- |
| 1:00–2:00 | S1. Bring the stack up, or confirm it is already up. Valid TLS, or a written blocker. Comment #5 and #6 with status lines only. | Both hosts show a valid cert, or the blocker is in the handoff. |
| 2:00–3:00 | Neutral Flutter shell. Northstar Maker Collective. Gherkin first, then tests. | `flutter test` for the shell passes. |
| 3:00–4:00 | Serve the shell on demo. Maestro smoke. Squash-merge when CI is green and the diff is reviewed if it is complex. | The live demo page shows the collective name. Grade **C**. |
| 4:00–5:00 | Seed personas (#8) and tests. Fake people only. | The seed verify passes. |
| 5:00–6:00 | Reset (#9) and tests. One app at a time. | The reset verify passes. |
| 6:00–7:00 | Protected token (#10): 401, 200, 429, 403, and tests. | The token tests pass. Grade **C+** if seed and reset are written too. A merge may still be waiting. |
| 7:00–8:00 | Extra Maestro flows. Split coverage notes (real-world vs error-path). CodeRabbit cycle. | The notes are in the handoff. Green, reviewed PRs on this repo are merged. |
| 8:00–9:00 | Read-only discovery notes with no private data. Refresh the handoff. Stop. If an earlier slice slipped, finish that instead of discovery. | The handoff matches what shipped, and the night has stopped. |

BEMA colors only if the C+ block finishes early: `#222222`, `#2A2A2A`, `#FFFFFF`, `#DC2626`. No logo.

## By quarter hour

Each line is the intent for that slot. A boot problem or a CodeRabbit review moves later lines later. It does not add Forgejo, DNS, a bucket, or a logo.

- **1:00** — Recheck the stack. Confirm `.env` is mode 600. Do not print it. Do not reboot again. — Done when compose is up, or the boot error is written down.
- **1:15** — Curl both HTTPS hosts. — Done when both show a valid cert, or the TLS error is written down.
- **1:30** — If TLS failed, read the Caddy logs and fix boot only. If TLS already passed, draft the #5 and #6 status lines. — Done when the cert holds, or the blocker names the failing check.
- **1:45** — Comment #5 and #6 with status lines only. — Done when both issues have a comment and the comment has no secrets.
- **2:00** — If TLS is still blocked, stay on boot. Do not start the shell. If TLS passed, write the Gherkin scenario for Northstar Maker Collective. — Done when the scenario exists, or boot is still the only task.
- **2:15** — Failing widget test for that scenario. — Done when the test fails because the shell is missing. Slides if still on TLS.
- **2:30** — Neutral shell: home, placeholder feed, placeholder profile. No BEMA palette. — Done when the test passes.
- **2:45** — `flutter test` and `flutter build web`. — Done when both commands pass.
- **3:00** — Point the demo docroot at that build. — Done when the serve change is in the PR.
- **3:15** — CI runs format, analyze, test, and the web build. Keep the coverage ratchet. No 100% gate. — Done when that workflow change is in the PR.
- **3:30** — Redeploy. Curl the demo host. Maestro smoke with `openLink`. — Done when the live page shows the collective name and the Maestro result is noted.
- **3:45** — Squash-merge if CI is green and CodeRabbit has reviewed a complex diff. Typo-only docs may merge without a review. This repo only. — Done when `main` has the shell, or the review wait is written and the next tests have started.
- **4:00** — Seed scenario (#8). Fake personas, no real people. — Done when the scenario names the seed.
- **4:15** — Idempotent seed for both apps. — Done when a second run does not add rows.
- **4:30** — Seed verify. — Done when the verify command passes.
- **4:45** — Seed PR. Request CodeRabbit if the diff is complex. Keep writing reset tests while the review waits. — Done when the PR is open.
- **5:00** — Reset scenario (#9). One app, one transaction, the other database untouched. — Done when the scenario exists.
- **5:15** — Reset script. — Done when a failed reset rolls back and leaves the other database alone.
- **5:30** — Reset verify. — Done when the verify command passes.
- **5:45** — Reset PR. CodeRabbit if complex. Start the token tests while the review waits. — Done when the PR is open.
- **6:00** — Token tests first (#10): missing unlock returns 401, valid unlock returns 200. — Done when those tests exist and fail for the right reason.
- **6:15** — Burst returns 429. A token for the other app returns 403. — Done when those tests exist.
- **6:30** — Implement the persona route until all four tests pass. — Done when the token test file is green.
- **6:45** — Token PR. CodeRabbit if complex. — Done when the PR is open. Grade **C+** if seed, reset, and token tests are written, even if a merge is still waiting.
- **7:00** — Extra Maestro flows on the live demo hosts. Include `refugedemo.web.app` only if that hosting deploy already exists. — Done when the extra flow result is noted.
- **7:15** — Coverage note: real-world tests versus error-path tests. Do not lower the baseline. Do not add a 100% gate. — Done when the note is in the handoff.
- **7:30** — CodeRabbit cycle. Answer review comments. Keep tests running. — Done when comments are answered, or the remaining wait is named.
- **7:45** — Squash-merge green, reviewed PRs on this repo only. If C+ already landed, BEMA colors may start. No logo. — Done when those PRs are merged, or the remaining wait is named.
- **8:00** — If seed, reset, token, or the shell slipped, finish that slice. Discovery waits. — Done when the slipped slice has a PR or a written blocker.
- **8:15** — If the shell is up, this discovery quarter can become the PowerSync proof: one small published table, one sync round, a second client or a reload shows the same row. Otherwise, read-only discovery notes against the public slice plan. No private data. Do not rip out TLS, the shell, or Maestro. — Done when that proof or the note exists, or this slot was used on a slipped slice.
- **8:30** — Refresh the handoff: grade, TLDR, WIP, Waiting, and the newest log line. — Done when the grade matches the live hosts.
- **8:45** — Stop. Leave Forgejo, DNS, a new hostname, a bucket, a logo, and Belong production unstarted. — Done when the handoff says the night stopped.
