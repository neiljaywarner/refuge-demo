# Refuge Demo — Saturday Plan & Live Status (`28nov_pm_plan_and_status.md`)

> **Cross-Linked Tracked Docs:** [3 Dec Status (`3dec_status.md`)](./3dec_status.md) · [Live Sprint Tracker (`status.md`)](./status.md) · [All Demo Grades (`demo_readiness_all_demo_grades.md`)](./demo_readiness_all_demo_grades.md) · [Packages & Modules Status (`refuge_packages_status.md`)](./refuge_packages_status.md) · [Live Handoff (`28nov_1218am_status_and_progress.md`)](./28nov_1218am_status_and_progress.md) · [Evening Order & Stretch Goals (`stretch_goals.md`)](./stretch_goals.md) · [Clock Hours Plan (`clock_hours_plan.md`)](./clock_hours_plan.md) · [Workspace Rules (`AGENTS.md`)](./AGENTS.md) · [README](./README.md) · [Spike Plan (`27novminirefugedemospike.md`)](./27novminirefugedemospike.md) · [Wiki Home](./docs/wiki/Home.md) · [Ops Runbook](./docs/ops.md) · [Private Pub Guide](./docs/private_pub_registry.md)
> **Local Untracked Notes (Not Committed):** `full_plan_for_saturday.md`, `demo-Readiness.md`, `1pm_resume.md`, `9:30am_check.md`
>
> **Historical planning snapshot:** `2026-11-28 16:57 CT` (`America/Chicago`) · **Reconciliation Updated:** `2026-12-06 22:36 CT` · **Repository:** `neiljaywarner/refuge-demo` (public MIT)
> **Live Hosts:** `https://demo.refugesite.com` (**Grade B** baseline; `#107`/`#108` await redeploy) · `https://bemademo.refugesite.com` (placeholder) · `https://salesdemo.refugesite.com` (static site live)

---

## 1. TL;DR

- **Current docs slice (`#259`):** Music Clubs wiki notes sit beside the K-pop Listening Club page from `#257`, merged with `main` at `39dd0b1`. The live host still serves Northstar Maker Collective. The live sales website still shows the previous use-cases page. This docs change does not deploy.
- **Current Marketing Grade:** **B** (`#46` squash-merged on `main` as `67ce03a` via PR `#84` and live on `https://demo.refugesite.com`). Visitors can write a post in `Show & Tell`, tap any post or gathering for details, and reload the browser without losing their post.
- **Immediate Next Goal (Grade B+):**
  1. **Merged in git:** `#47` is on `main` as `#107` (Workshop Notes and three seeded members). `#48` is on `main` as `#108` (a direct message that survives reload).
  2. **Still outstanding:** redeploy the demo and run the live B+ check. This docs change does not deploy, so the live grade stays **B**.
- **Landed on `main` since Nov 28 (`#50`–`#59`, `#73`, `#74`, `#75`, `#84`, `#89`, `#92`, `#102`, `#103`, `#105`, `#106`, `#107`, `#108`, `#110`, `#116`):** Android Gradle/`com.refugesite.demo`, Patrol `4.10.0` smoke & journeys, Test Lab runner/`aapt2`/workflow, Material Icons + detail pages, `salesdemo` Caddy vhost, `#46`–`#48` demo flows, R2 backup tooling, `refuge_ui 0.1.0`, Dartdoc guide, Forgejo 15 private Pub registry (`#106`, `Closes #15`), shared Postgres club booking backend (`#103`, `Part of #82`/`#83`; `#90`/`#93`/`#109` closed superseded), split `just` gates (`#110`), and generated-file CodeRabbit filters (`#116`).
- **Stretch Gate (Strictly After B+ Live + Maestro Pass):**
  1. Neutral Golf-Club demo community (`Fairway Oaks Golf Club`, zero private source copied).
  2. Course module + Mux playback adapter/stub (`MUX_*` empty on VPS -> interactive stub + verify script).
  3. GetStream realtime call/huddle adapter/stub (`DEMO_STREAM_API_*` empty on VPS -> interactive stage stub + verify script).
- **Verified Test Bench:** Flutter `3.47.7` / Dart `3.13.5`, `chrome`, `macos`, Android emulator `emulator-5558` (Android 17 API 37), GitHub MCP (48 tools), Maestro MCP (10 schemas + CLI runner `chromium`/`pixel_9a`), Marionette MCP (20 tools connected), Patrol MCP (6 tools connected), Dart MCP (13 tools connected).

---

## 2. Reverse-Chronological Activity Log (Newest First)

- **2026-12-06 22:36 CT** — Reconciled PR `#96` after `#106` (`46c8d83`, `Closes #15`), `#103` (`9cf76b0`, `Part of #82`/`#83`), `#110` (`5a06b96`), and `#116` (`2b69394`) merged onto `main`, and `#109`, `#93`, and `#90` closed as superseded (with `#90`/`#93` branches preserved). Applied remaining CLI review accuracy fixes (`infra/compose.yaml`, tracked notes list, fallback host wording, Club Vertical B+ rubric, CI jobs list) while keeping the 9-file docs scope. — GitHub PR/CI state checked via MCP; this change does not deploy. — Wait for green CI on `#96`, then squash-merge (`Closes #40`).
- **2026-12-03 01:08 CT** — Reconciled docs PR `#96` with `main` for `#101`; kept the nine-file docs slice and preserved the README backup links, Android/Test Lab records, and Patrol history. — Verified against `af10a21`. — Wait for fresh CI and CodeRabbit review before squash-merge.
- **2026-11-28 16:57 CT** — **5:00 PM Sync: Never-Wonder `LIVE WIP TL;DR` rule, `stretch_goals.md` refresh, Dart LOC/token issues & fresh-window takeover prompt.** Added mandatory Section 0 `LIVE WIP TL;DR` rule and Dart 3.10+ (`=>`, dot-shorthand, `HookWidget`) rule to `GEMINI.md`, `AGENTS.md`, and `.cursor/rules/ticket-bdd.mdc`; replaced stale overnight text in [`stretch_goals.md`](./stretch_goals.md) with accurate 5:00 PM B -> B+ -> Stretch order; corrected `packages/refuge_core` `README`/`CHANGELOG` note in `refuge_packages_status.md`; filed cross-repo Dart LOC/token issues (`refuge-demo#95`, `refuge#1040`, `refuge-club-demos#4`, `refuge-salesdemo#8`, plus tracker issues); wrote `5pm_fresh_session_takeover_prompt.md` and pushed Docs Hub PR via GitHub MCP. — Rule edits, issue creation receipts, `status.md` Section 0 live. — Squash-merge Docs Hub PR -> ship `#47` -> `#48` (Grade B+) -> Stretch.
- **2026-11-28 16:42 CT** — **Merged `#46` Maestro screenshot verified & portfolio docs added.** Visually verified `46_after_reload.png` from the merged live `#84` deployment (`Weekend CNC enclosure test fit` persisted beside `Quiet workspace setup for weekend electronics projects`, Material icons crisp). Created [`demo_readiness_all_demo_grades.md`](./demo_readiness_all_demo_grades.md) (6 tracks: `demo`, `salesdemo`, `bemademo`, `golfclub`, `runclub`, Cohort Guild contract) and [`refuge_packages_status.md`](./refuge_packages_status.md) (`refuge_core` + all Forge module readiness/ETAs), refreshed cross-links across `status.md`, `28nov_1218am_status_and_progress.md`, and `README.md`, and verified zero stale `.tgz` archives remain in VPS `/tmp` (only temporary `/tmp/demo-web*.tgz` deploy tarballs were used to unpack static `apps/demo/build/web` to `/opt/refuge-demo/sites/demo`). — Merged `#46` screenshot, `ls /tmp /opt/refuge-demo` on VPS, GitHub issue triage (`#60`–`#88`). — Push Docs Hub PR via GitHub MCP and start `#47`.
- **2026-11-28 16:15 CT** — **Grade moves C -> B.** Squash-merged PR `#84` (`67ce03a`, closes `#46`) after all 4 CI jobs (`infra-validate`, `server-and-isolation`, `packages-and-ratchet`, `powersync-proof`) and CodeRabbit review (`Merge Risk: Low`) completed; merged `#46` + `#74` web build extracted to `refuge-vps:/opt/refuge-demo/sites/demo`. Renamed `28nov_am_plan_and_status.md` to `28nov_pm_plan_and_status.md`, added complete GitHub (48) and Maestro (10) MCP tool inventories to Appendix A and rules, and switched remote Git operations strictly to GitHub MCP (`create_branch`, `push_files`, `create_pull_request`, `merge_pull_request`). — PR `#84` (`67ce03a`), all 4 CI jobs green, Maestro live check running on merged build. — Verify merged `#46` Maestro screenshot, cross-link all companion docs, and ship `#47`.
- **2026-11-28 16:10 CT** — Merged `origin/main` (`b613219`) into `feat/46-visitor-post-reload` (`41809c3`), preserving `patrol: 4.10.0`, `uses-material-design: true`, `#74` tap-to-open `_PostDetail`/`_CallDetail` views, and `#46` composer + `DemoLocalStore`. All 12 `apps/demo` tests, 7 `refuge_core` tests (`97.44%` vs `85.00%` baseline), 9 FTL tests, `verify_patrol_demo.sh`, `verify_ftl_workflow.sh`, and `verify_demo_web_fonts.sh` passed. — `41809c3` CI run `46195318439`. — Extract tarball & squash-merge PR `#84`.
- **2026-11-28 16:00 CT** — Deployed initial `#46` build and passed live Maestro `46_visitor_post_reload.yaml` on both desktop (`1280x900`) and mobile (`390x844`) viewports against `https://demo.refugesite.com`, with before/after reload screenshots visually inspected. — Maestro desktop + mobile screenshots; `curl -fsSI` HTTP/2 200 on `demo`, `bemademo`, `salesdemo`. — Merge `origin/main` into PR `#84`.
- **2026-11-28 09:58 CT** — Verified live Marionette MCP Chrome debug session (`connect`, `get_interactive_elements`, `enter_text`, `tap`, `scroll_to`, `take_screenshots`), catching missing Material icon font on web before `origin/main` merge. — Marionette screenshot & `10/10` widget tests. — Release web build.
- **2026-11-28 09:22–14:41 CT** — Merged `#43` (`f087d96`, Show & Tell + seeded post), `#44` (`367cc24`, redaction), `#50`/`#52` Android Gradle + `:app`, `#55` Patrol `4.10.0`, `#57`/`#59` FTL runner/workflow, `#75` (`salesdemo` Caddy vhost), and `#74` (Material icons + detail views). — `git log` on `origin/main`. — Continue `#46 -> #47 -> #48`.

---

## 3. Milestones & Mini-Milestones

| ID | Milestone / Mini-Milestone | Issue / PR | Start (CT) | End (CT) | State | Proof & Notes |
| --- | --- | --- | --- | --- | --- | --- |
| **M1–M4c** | VPS bootstrap, Caddyfile, Wiki/ADRs, dual Serverpod + Postgres isolation, `refuge_core` ratchet | `#13`, `#16`, `#17`, `#18`, `#19`, `#20` | `23:08` (Nov 27) | `00:42` | **COMPLETE** | Merged on `main`; isolation & routing verified |
| **S1–S3** | Live TLS (`demo`, `bemademo`), neutral Flutter shell served on `demo.refugesite.com` | `#21`–`#25` (`Closes #1`) | `00:38` | `01:02` | **COMPLETE** | HTTP/2 200 both hosts; shell live (Grade C) |
| **PS** | Self-hosted PowerSync proof beside Postgres (1GB slot cap, offline write + second read) | `#35` (`Closes #34`) | `01:16` | `01:49` | **COMPLETE** | `verify_powersync.sh --live` & CI `powersync-proof` |
| **SP** | Seeded `Show & Tell` space & first post on home (`#42`) | `#43` (`Part of #42`) | `02:02` | `09:22` | **COMPLETE** | `f087d96` merged; live on `demo.refugesite.com` |
| **M-Mob** | Redaction, Android `:app`, Patrol `4.10.0`, FTL runner/workflow, Material icons, detail views, `salesdemo` Caddy vhost | `#44`, `#50`, `#52`, `#55`, `#57`, `#59`, `#74`, `#75` | `09:30` | `14:41` | **COMPLETE** | Landed on `main` (`b613219`) |
| **M-46** | **Grade B:** `Show & Tell` post composer + reload persistence + Marionette/Semantics + Maestro live proof | `#46` / PR `#84` | `09:53` | `16:15` | **COMPLETE** | Squash-merged (`67ce03a`); Maestro desktop & mobile screenshots green |
| **M-Docs** | Sync cross-linked PM docs, portfolio grades (`demo_readiness_all_demo_grades.md`) & module statuses (`refuge_packages_status.md`) | Part of `#38`, Closes `#40` (`#96`) | `2026-11-28 16:38` | | **IN-PROGRESS** | `#96` reconciled after `#106`/`#103`/`#110`; CI check in progress |
| **M-47** | Workshop Notes + three seeded members | `#47` / `#107` | `2026-12-03` | `2026-12-03` | **MERGED** | On `main` (`a54ae87`). Live redeploy has not happened. |
| **M-48** | Direct message surviving reload | `#48` / `#108` | `2026-12-03` | `2026-12-04` | **MERGED** | On `main` (`ba2d9b2`). Live B+ check is still open. |
| **M0a / M0b** | `refuge_ui 0.1.0` + Forgejo 15 private Pub registry (`pub.refugesite.com`) + Dart CLI + CI proof | `#102` + `#106` (`Closes #15`) | `2026-12-03` | `2026-12-06` | **MERGED** | `#102` (`730231c`) + `#106` (`46c8d83`) on `main`; VPS Caddy append & publish remain |
| **M-Clubs** | Shared Postgres club booking/RSVP backend (`x-club-guest` isolation, `demo` flavor guard) | `#103` (`Part of #82`/`#83`) | `2026-12-03` | `2026-12-06` | **MERGED** | `#103` (`9cf76b0`) on `main`; `#90`/`#93` closed superseded with branches preserved |
| **M-DX** | Split `just` gates + `.cursor/rules/demo-gates.mdc` + generated-code CodeRabbit filter | `#110` + `#116` | `2026-12-04` | `2026-12-06` | **MERGED** | `#110` (`5a06b96`) and `#116` (`2b69394`) on `main` |
| **M-Golf** | Stretch 1: Neutral Golf-Club community (`Fairway Oaks Golf Club`) via switcher/`?demo=golf` | New MCP issue | | | **LOCKED (B+ Gate)** | Starts only after Grade B+ live + Maestro pass |
| **M-CourseMux** | Stretch 2: Course syllabus/progress + Mux playback adapter/stub + `verify_mux_module.sh` | New MCP issue | | | **LOCKED (B+ Gate)** | `MUX_*` unset -> interactive stub |
| **M-Stream** | Stretch 3: GetStream Zoom/Discord-like huddle stage adapter/stub + `verify_stream_module.sh` | New MCP issue | | | **LOCKED (B+ Gate)** | `DEMO_STREAM_*` empty -> interactive stage stub |

---

## 4. Next 7 Planned Slices (Historical Nov 28 Queue Reconciled Dec 6)

| Order | Slice | Target Issue | Status / Condition | Scope & Done When |
| :---: | :--- | :---: | :---: | :--- |
| **1** | **Cross-Linked Docs, Grades & Packages Hub** | `Part of #38`, `Closes #40` (`#96`) | **ACTIVE (PR `#96`)** | Reconciled 9 files on `main`; squash-merge once CI is green (`Closes #40`) |
| **2** | **Live check of Workshop Notes** | `#47` / `#107` | After redeploy | Code is on `main`. Outstanding work is a demo redeploy and a live screenshot. This docs change does not deploy. |
| **3** | **Live check of the direct message (`Grade B+`)** | `#48` / `#108` | After redeploy | Code is on `main`. Outstanding work is the same redeploy plus desktop (`1280x900`) and mobile (`390x844`) checks. |
| **4** | **Stretch 1: Neutral Golf-Club Community** | New (MCP) | Locked on B+ gate | `Fairway Oaks Golf Club` (`?demo=golf` / switcher), 3 club spaces, 3 club personas, reload-persistent posts/DMs, zero private code, Maestro screenshot |
| **5** | **Stretch 2: Course Module + Mux Stub** | New (MCP) | Locked on B+ gate | 3-lesson cohort syllabus + completion persistence + env-driven `MuxLessonAdapter` stub + `verify_mux_module.sh`, Maestro proof |
| **6** | **Stretch 3: GetStream Realtime Huddle Stub** | New (MCP) | Locked on B+ gate | Env-driven `StreamCallAdapter` huddle stage (join/leave, mute, speaker tile, watch-together card) + `verify_stream_module.sh`, Maestro proof |
| **7** | **B+ Regression + Club Client Slices + Live Registry** | `#82`, `#83`, `#87`, `#15` VPS | Queued | Live B+ check on `demo.refugesite.com`, `ClubApiClient` (`x-club-guest`) + Caddy CORS + `apps/golfclub`/`apps/runclub`, safe VPS `pub.refugesite.com` append/publish |

---

## 5. WIP & Waiting On (with Conditions to End)

| Item | Status | Condition to End |
| :--- | :--- | :--- |
| **Docs, Grades & Packages Hub PR (`#38` / `#40`)** | `IN-PROGRESS` | Reconciled in `#96` over `#106`/`#103`/`#110`; green CI before squash-merge |
| **Dart style enforcement draft (`#114` / `#115`)** | `IN-PROGRESS` | Reconcile `AGENTS.md` + status log after `#96`, harden `dart_changed_style.sh`, green CI, squash-merge |
| **`#47` Workshop Notes + three seeded members** | `MERGED` | `#107` is on `main`. Live check ends after the demo is redeployed and a screenshot passes. |
| **`#48` Direct message + reload (`Grade B+`)** | `MERGED` | `#108` is on `main`. Live B+ check is still open. This docs change does not deploy. |
| **Stretch (Golf / Course / Mux / Stream)** | `LOCKED` | Grade B+ live on `https://demo.refugesite.com` AND Maestro-passed |
| **Live Mux / GetStream credentials** | `NOT CONFIGURED` | Keys unset in VPS `.env`; modules ship with safe env adapters + interactive stubs (zero purchases) |

---

## 6. FAQ (For Execution Models & Human Reviewers)

1. **Why do we NEVER run `git push`, `git pull`, or `git fetch` in the shell?**
   Remote Git pushes trigger repeated approval prompts in the sandboxed terminal. Using the **`github` MCP server** (`create_branch`, `push_files`, `create_or_update_file`, `create_pull_request`, `merge_pull_request`, `get_file_contents`) pushes commits and manages branches/PRs cleanly with zero shell push prompts.
2. **How do we keep unsandboxed terminal commands from prompting repeatedly?**
   Always invoke `ssh`, `scp`, `flutter`, and `maestro` as **single standalone commands** (never chained with `&&`, `;`, `||`, or `cd ... &&`) and reuse identical file paths like `/tmp/demo-web.tgz` so prefix approvals match cleanly.
3. **How do we deploy `apps/demo` web updates safely to `https://demo.refugesite.com`?**
   Fetch `main` and confirm the checkout contains `#107` (`a54ae87`, Workshop Notes) and `#108` (`ba2d9b2`, the reload-persistent direct message) before the Flutter release build. Then build locally (`flutter build web --release --no-wasm-dry-run`), pack `/tmp/demo-web.tgz` with `COPYFILE_DISABLE=1 tar`, `scp` to `refuge-vps`, and extract into `/opt/refuge-demo/sites/demo`. Do **not** recreate containers or run `git pull` on `refuge-vps`.
4. **Why is `Northstar Maker Collective` kept free of courses/video on default `/`?**
   The B+ bar forbids courses, billing, video, or logos on the core Northstar demo. Stretch communities/modules live behind an explicit top-bar switcher pill and URL query (`?demo=golf`, `?demo=modules`) so `/` always stays pure B+.

---

## 7. Troubleshooting

- **Flutter Web Canvas Hides Strings from Maestro Hierarchy:**
  - *Fix:* Keep `SemanticsBinding.instance.ensureSemantics()` active on `kIsWeb` in `apps/demo/lib/main.dart`, AND capture + visually inspect `takeScreenshot` PNGs before claiming pass.
- **`TestWidgetsFlutterBinding` vs `MarionetteBinding` Collision in `flutter test`:**
  - *Fix:* Guard `WidgetsBinding.instance` in `try/catch` in `apps/demo/lib/main.dart` before calling `MarionetteBinding.ensureInitialized()` (`kDebugMode`) or `WidgetsFlutterBinding.ensureInitialized()`.
- **Marionette Web `hot_restart` Error in Chrome Debug (`s1.hotRestart`):**
  - *Fix:* Use terminal `R` on `flutter run` or a full browser reload (`openLink` / `window.location.reload()`) to test web reload persistence.
- **Dirty PR Merge State (`mergeable_state: "dirty"`):**
  - *Symptom:* GitHub Actions CI does not trigger when a PR conflicts with `main`.
  - *Fix:* Call `github:update_pull_request_branch` (or create a fresh branch from `main` via `github:create_branch` + `github:push_files`). Never force-push.
- **CI Privacy / Secret Firewall Failure:**
  - *Fix:* Never include local home paths, personal emails, private client/church identifiers, raw VPS IPs, or `.env`/keys in any committed file or PR body.

---

## Appendix A — Automated Verifications & Complete MCP Tool Inventories

### A1. CI Pipeline, Unit/Widget Tests, Coverage Ratchet & Verify Scripts
| Verification | Command / Trigger | Passing Condition |
| --- | --- | --- |
| **CI Privacy & Secret Scan** | `.github/workflows/ci.yml` (`infra-validate`) | Credential-pattern grep excludes `docs/` and `.github/workflows/ci.yml` and matches only specific key shapes. It is not a complete privacy check. A separate check rejects tracked `.env` files except `.env.example`. Another grep flags a home-directory prefix, listed email domains, and one origin-IP prefix, and that grep does not exclude `docs/`. |
| **Shell Syntax & Patrol / FTL / Android** | `bash infra/scripts/verify_patrol_demo.sh`, `verify_ftl_workflow.sh`, `verify_demo_android.sh`, `verify_caddy_routing.sh` | All exit 0 |
| **Web Icon Font Check** | `bash infra/scripts/verify_demo_web_fonts.sh apps/demo/build/web` | `FontManifest.json` ships `MaterialIcons-Regular.otf` |
| **Dart Formatting & Analysis** | `dart:analyze_files` MCP + `dart format --output=none --set-exit-if-changed` | 0 diagnostics / 0 formatting diffs |
| **Core Unit Tests & Ratchet** | `dart test --coverage-path coverage/refuge_core.lcov packages/refuge_core` + `dart run tool/check_coverage_ratchet.dart --lcov coverage/refuge_core.lcov --baseline .coverage_baseline` | All pass; coverage `>= 85.0%` (currently `97.44%`, no 100% gate) |
| **Firebase Test Lab Support Tests** | `dart test test/firebase_test_lab_support_test.dart` | All pass |
| **Forgejo Pub CLI Unit Tests** | `dart test test/forgejo_pub_cli_test.dart` | 7/7 pass |
| **BDD & Patrol Widget Tests** | `flutter test apps/demo/test` + `flutter test packages/refuge_ui/test` | All `patrolWidgetTest` & `testWidgets` (including reload & 360px viewport) pass |
| **Web Release Build** | `flutter build web --release --no-wasm-dry-run` (in `apps/demo`) | Release JS/WASM bundle compiles cleanly |
| **GitHub Actions CI (5 + 1 Jobs)** | `.github/workflows/ci.yml` (`infra-validate`, `server-and-isolation`, `packages-and-ratchet`, `powersync-proof`, `forgejo-pub-proof`) + `.github/workflows/club-slots.yml` (`postgres-and-http`) | All active checks `success` on PR HEAD |

### A2. GitHub MCP Server Tools (All 48 Tools — Primary Remote Git & PR Interface)
Use these tools instead of terminal `git push`/`pull`/`fetch` or GitHub web forms:
1. `actions_get` — Get workflow run details.
2. `actions_list` — List repository workflow runs/workflows.
3. `actions_run_trigger` — Trigger a `workflow_dispatch` workflow.
4. `add_comment_to_pending_review` — Add a line comment to a pending PR review.
5. `add_issue_comment` — Post a comment (e.g. `@coderabbitai review`) or reaction on an issue/PR.
6. `add_reply_to_pull_request_comment` — Reply to a PR review thread comment.
7. `create_branch` — Create a remote branch from `main` or another branch.
8. `create_or_update_file` — Commit a single file directly on a remote branch.
9. `create_pull_request` — Open a pull request from a remote branch.
10. `create_repository` — Create a repository.
11. `delete_file` — Delete a file from a remote branch.
12. `delete_repository` — Delete a repository (restricted; unused here).
13. `fork_repository` — Fork a repository.
14. `get_commit` — Inspect a commit and its changed files.
15. `get_file_contents` — Read files/directories from any remote branch/ref.
16. `get_job_logs` — Download CI job logs for failed/running workflows.
17. `get_label` — Read metadata for a repository label.
18. `get_latest_release` — Fetch latest release metadata.
19. `get_me` — Verify authenticated GitHub user identity.
20. `get_release_by_tag` — Fetch release by tag name.
21. `get_tag` — Fetch tag object details.
22. `get_team_members` — List members of an organization team.
23. `get_teams` — List organization teams.
24. `issue_read` — Read an issue, its comments, labels, parent, or sub-issues.
25. `issue_write` — Create or update an issue cleanly (never web forms).
26. `list_branches` — List repository branches.
27. `list_commits` — List commits on a branch or ref.
28. `list_issue_fields` — List organization/repo custom issue fields.
29. `list_issue_types` — List supported issue types.
30. `list_issues` — List and filter repository issues.
31. `list_pull_requests` — List and filter pull requests.
32. `list_releases` — List repository releases.
33. `list_repository_collaborators` — List repository collaborators.
34. `list_tags` — List repository tags.
35. `merge_pull_request` — Merge or squash-merge an open green PR.
36. `pull_request_read` — Read PR details, diff, files, commits, check runs, reviews, comments, and review threads.
37. `pull_request_review_write` — Create, submit, or delete PR reviews.
38. `push_files` — Push up to 10 modified/created files to a remote branch in a single atomic commit.
39. `search_code` — Search code across repositories.
40. `search_commits` — Search commit history.
41. `search_issues` — Search issues by query/labels.
42. `search_pull_requests` — Search pull requests.
43. `search_repositories` — Search repositories.
44. `sub_issue_write` — Attach/reorder sub-issues.
45. `ui_get` — Fetch GitHub UI resource context.
46. `update_issue_comment` — Edit an existing issue/PR comment.
47. `update_pull_request` — Edit PR title, body, base, or state.
48. `update_pull_request_branch` — Merge `base` into PR `head` cleanly on GitHub.

### A3. Maestro MCP Server Tools (All 10 Tools + CLI E2E Runner)
Always start with `list_devices`, then `inspect_screen`, then `run` (`url` + `openLink` for web flows; `appId` + `launchApp` for mobile). If Maestro MCP is unavailable, use the `maestro` CLI on PATH (`--test-output-dir` outside git):
1. `list_devices` — List available local devices (`chromium`, `pixel_9a`, `pixel_6`, `medium_phone`).
2. `inspect_screen` — Dump the current view hierarchy (`ui_schema` + `elements`) before authoring selectors.
3. `take_screenshot` — Capture a visual screenshot of the connected screen.
4. `run` — Validate and execute inline YAML, flow files, or a tagged directory (`device_id` required).
5. `cheat_sheet` — Fetch Maestro YAML command reference and best practices.
6. `open_maestro_viewer` — Launch the visual Maestro Studio/viewer UI.
7. `list_cloud_devices` — List available Maestro Cloud `{device_model, device_os}` targets.
8. `run_on_cloud` — Submit flows to Maestro Cloud asynchronously.
9. `get_cloud_run_status` — Poll a cloud run's status and URLs.
10. `describe_cloud_run` — Fetch metadata and artifacts for a finished cloud run.
- **Verified Live Flows:**
  - `.maestro/46_visitor_post_reload.yaml` — Passed on `https://demo.refugesite.com` (`1280x900` desktop & `390x844` mobile) with before/after reload screenshots visually verified.

### A4. Marionette MCP Server Tools (All 20 Tools — Connected & App-Wired in `main.dart`)
Wired via `marionette_flutter: ^0.7.0` (`MarionetteBinding.ensureInitialized()` in `kDebugMode`) + `ValueKey` selectors:
1. `connect` · 2. `disconnect` · 3. `get_interactive_elements` · 4. `tap` · 5. `double_tap` · 6. `long_press` · 7. `secondary_tap` · 8. `enter_text` · 9. `scroll_to` · 10. `swipe` · 11. `pinch_zoom` · 12. `press_back_button` · 13. `press_key` · 14. `take_screenshots` · 15. `get_logs` · 16. `hot_reload` · 17. `hot_restart` · 18. `set_device_config` · 19. `list_custom_extensions` · 20. `call_custom_extension`.
- **Verified Session (`09:58 CT`):** Connected to Chrome debug VM Service, drove `composer.postInput` + `composer.postSubmit` + `scroll_to` + `take_screenshots`, catching missing Material icon font on web.

### A5. Patrol MCP Server Tools (All 6 Tools — Connected; `emulator-5558` Detected)
Complementing in-repo `patrol: 4.10.0` (`apps/demo/integration_test/home_smoke_test.dart`) and `patrol_finders` widget tests:
1. `devices` (`emulator-5558` Android 17 API 37 detected) · 2. `run` · 3. `screenshot` · 4. `native-tree` · 5. `status` · 6. `quit`.

### A6. Dart MCP Server Tools (All 13 Tools — Connected)
1. `analyze_files` · 2. `pub` · 3. `pub_dev_search` · 4. `roots` · 5. `lsp` · 6. `rip_grep_packages` · 7. `read_package_uris` · 8. `dtd` · 9. `get_runtime_errors` · 10. `hot_reload` · 11. `hot_restart` · 12. `widget_inspector` · 13. `flutter_driver_command`.

---

## Appendix M — Manual & Visual Verifications (Filled Out)

| Check | Target | Exact Verification Steps | Expected Visual & UX Quality Bar | Current Status & Evidence |
| --- | --- | --- | --- | --- |
| **M1. Live Domain Health** | `demo`, `bemademo`, `salesdemo` | `curl -fsSI` all three `https://*.refugesite.com` hosts | All return HTTP/2 200 with valid TLS; zero errors | **PASS** (`16:00 CT`, HTTP/2 200 all 3 hosts) |
| **M2. First Paint & Tone** | `https://demo.refugesite.com` | Hard-load on desktop (`1280x900`) & phone width (`390x844`) | Never stuck on loading text; calm teal (`#0F766E`) Material 3 cards; crisp Material icons; zero clipping | **PASS** (`16:00 CT` Maestro desktop & mobile screenshots inspected) |
| **M3. Visitor Post + Reload (`#46`, Grade B)** | `https://demo.refugesite.com` | Write post in `Show & Tell` composer -> tap `Post update` -> reload browser -> tap post/call for detail screen | New post persists beside `"Quiet workspace setup..."` after full reload; detail pages open cleanly | **PASS (B)** — PR `#84` merged (`67ce03a`); Maestro desktop & mobile verified |
| **M4. Two Spaces + Three People (`#47`)** | `https://demo.refugesite.com` | Load Home -> inspect Spaces (`Show & Tell`, `Workshop Notes`) and the three seeded members | Lived-in community on first paint; zero empty tabs or horizontal clipping on 390px mobile | **CODE ON MAIN (`#107`).** Live check not run. Demo has not been redeployed. |
| **M5. Direct Message + Reload (`#48`, Grade B+)** | `https://demo.refugesite.com` | Pick a seeded member -> enter DM -> tap `Send message` -> reload browser | Sent message persists clearly after reload; default `/` has zero courses/billing/video/logo | **CODE ON MAIN (`#108`).** Live B+ check not run. |
| **M6. Stretch: Golf Club (`?demo=golf`)** | `https://demo.refugesite.com/?demo=golf` | Switch to `Fairway Oaks Golf Club` -> browse 3 spaces -> post & reload | Forest-green theme, neutral club content, zero private source copied | **LOCKED (Wait for B+)** |
| **M7. Stretch: Course / Mux / GetStream (`?demo=modules`)** | `https://demo.refugesite.com/?demo=modules` | Switch to `Modules Lab` -> toggle lesson video stub & completion -> join/mute/leave huddle stub | Explicit `"Demo Stub"` badges, zero crashes or mic/cam permission traps, reload keeps progress | **LOCKED (Wait for B+)** |
