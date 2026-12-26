# Refuge-demo status and progress

> **Cross-Linked Docs:** [3 Dec Status (`3dec_status.md`)](./3dec_status.md) · [Saturday PM Plan & Status (`28nov_pm_plan_and_status.md`)](./28nov_pm_plan_and_status.md) · [Sprint Tracker (`status.md`)](./status.md) · [All Demo Grades (`demo_readiness_all_demo_grades.md`)](./demo_readiness_all_demo_grades.md) · [Packages & Modules Status (`refuge_packages_status.md`)](./refuge_packages_status.md) · [README](./README.md) · [Wiki Home](./docs/wiki/Home.md) · [Ops Runbook](./docs/ops.md)

Snapshot: **2026-12-06 22:49 CT**. Update this file in place. Newest log line goes under **Log**, above older lines. Rules: `.cursor/rules/` and `AGENTS.md`. Always keep [`status.md`](./status.md) Section 0 (`LIVE WIP TL;DR`) updated before and after every task. Master PM tracker: [`28nov_pm_plan_and_status.md`](./28nov_pm_plan_and_status.md).

## TLDR

Rebased draft PR `#149` (`#143` / `#142`) onto `main` at `5c7e0cc`. Workspace lists `refuge_giphy`, `refuge_testing`, and `refuge_bdd_steps`. Forgejo rewrite keeps main’s indent-aware skip and `^0.2.0` for `refuge_core`/`refuge_ui`, and hosts `refuge_testing` at `^0.1.0`. CodeRabbit pump/scroll README fixes stayed. Format, analyze, `refuge_testing` 3/3, forgejo 8/8, and `refuge_bdd_steps` 12/12 passed. Does not deploy.

## WIP

Draft PR `#149` on `cursor/refuge-bdd-steps-4828` after rebase onto `main`. Do not merge from this pass. Do not deploy.

## Waiting

CI on rebased PR `#149`. Do not merge. Do not deploy.

#96 on `150b86d` records that the Forgejo service and verify script already exist, that the CI credential scan excludes `docs/` and is not a full privacy check, and that a demo web build confirms `#107` and `#108` are in the checkout first. `stretch_goals.md` was already off the untracked-notes list. This commit does not deploy and does not request a review.

On `main` through Dec 6: `#106` (`46c8d83`, closes `#15` Forgejo 15 private Pub registry/CLI/CI), `#103` (`9cf76b0`, shared Postgres club booking backend with `x-club-guest` isolation), `#110` (`5a06b96`, split `just format`/`analyze`/`test`/`status` gates), `#116` (`2b69394`, CodeRabbit generated-file filters), `#107` (`#47`), and `#108` (`#48`). `#109`, `#93`, and `#90` are closed as superseded (`#90`/`#93` branches preserved for extraction). `#96` fixes remaining docs-hub review findings (`Closes #40`) without deploying; `#115` (`Part of #114`, Dart style enforcement) queues next. Do not deploy. Do not tear the stack down.

The last verified live marketing grade is **B**: PR #84 (`67ce03a`, closes #46)
shipped a Show & Tell post that survived reload. The earlier Grade C assessment
predated that proof. No live demo was re-tested during this docs reconciliation.
#107 and #108 are on `main` (#47 and #48). This docs pull request does not deploy and does not re-check the live host.

On `main`, #89 (`9cd6885`) fixed the Android package check, #92 (`2ca1334`)
landed three Patrol journeys, and #73 (`af10a21`) landed backup and restore
tooling. Those merges do not establish a new live grade or R2 provisioning.

## Log

Newest first.

- **2026-12-25 21:26 CT** — Rebased `#149` onto `main` at `5c7e0cc`. Kept `refuge_giphy` plus `refuge_testing`/`refuge_bdd_steps` in `workspace:`. Forgejo rewrite kept main indent skip and `^0.2.0`, and still hosts `refuge_testing`/`refuge_ui`. Restored CodeRabbit pump, scroll, and README notes. — `dart format --output=none --set-exit-if-changed .` clean; `dart analyze --fatal-infos` clean; `dart test packages/refuge_testing` 3/3; `dart test test/forgejo_pub_cli_test.dart` 8/8; `flutter test` in `refuge_bdd_steps` 12/12. — Force-push with lease. Do not merge. Do not deploy.
- **2026-12-25 18:50 CT** — Rebased `#228` onto `main` at `16f3926` after `#218` squash-merged. Status-file conflicts only. Spotlight wiring and moderation preview both stayed in `demo_shell.dart`. Main’s nav clearance stayed. — `dart format --output=none --set-exit-if-changed apps/demo` clean; `flutter analyze apps/demo` and `dart analyze --fatal-infos apps/demo` clean; `flutter test apps/demo/test` printed `All tests passed!` (53). — Push the rebased branch. Do not merge. Do not deploy.
- **2026-12-25 18:48 CT** — Started rebase of `#228` onto `main` at `16f3926` after `#218` squash-merged. Status-file conflicts only. Spotlight wiring and moderation preview both stayed in `demo_shell.dart`. — Conflict markers in `status.md`, `3dec_status.md`, and this handoff. — Finish format, analyze, and tests, then push. Do not merge. Do not deploy.
- **2026-12-25 18:41 CT** — Rebased `#228` onto `main` at `56e9cfb` after `#226` (`e0e1299`) and `#227` (`56e9cfb`). Composer conflict kept pause/hide behavior and main’s `_RevealBottomOnChange` nav clearance. — `dart format --output=none --set-exit-if-changed apps/demo` clean; `dart analyze --fatal-infos apps/demo` clean; `flutter test apps/demo/test` printed `All tests passed!` (51). — Push the rebased branch. Do not merge. Do not deploy.
- **2026-12-25 18:40 CT** — Rebased `#218` onto `main` at `56e9cfb` after `#226` (`e0e1299`) and `#227` (`56e9cfb`). Status-file conflicts only. Spotlight wiring stayed on `?preset=kpop-club`. Main’s nav clearance and web icons stayed. — `dart format --output=none --set-exit-if-changed apps/demo` clean; `dart analyze --fatal-infos apps/demo` clean; `flutter test apps/demo/test` printed `All tests passed!` (47). — Push the rebased branch. Do not merge. Do not deploy.
- **2026-12-25 17:49 CT** — Added Organizer/Member view switch and organizer-only moderation preview (`Part of #212`): Invite-only badge, pause/resume space, hide/restore post. Defaults to Member view. — `dart format --output=none --set-exit-if-changed apps/demo` clean; `dart analyze --fatal-infos apps/demo` clean; `flutter test apps/demo/test` printed `All tests passed!` (46). — Open a ready PR. Do not merge. Do not deploy.
- **2026-12-25 17:36 CT** — Started Organizer/Member view switch and organizer-only moderation preview (`Part of #212`) from `main` at `5be6a33`. — Branch `cursor/organizer-member-moderation-preview-15b9`. Dedicated `demo_moderation_preview.dart` so `demo_shell.dart` stays a small wiring diff beside open PRs `#218` and `#227`. — Write the feature scenario and widget tests, then the preview widgets. Do not merge. Do not deploy.
- **2026-12-25 17:32 CT** — Merged `main` at `5be6a33` (`#217`) into the regression-guard branch. Attach Media generation guard stayed intact. — `dart format --output=none --set-exit-if-changed .` clean; `dart analyze --fatal-infos` clean; `flutter test apps/demo/test` printed `All tests passed!` (43). — Push the merge. Do not merge the PR. Do not deploy.
- **2026-12-25 17:29 CT** — Attach Media now drops a sheet pick when `_snapshotGeneration` or the active preset changed while the sheet was open (`Part of #216`). Added `390×844` K-pop widget tests for a 2-line composer `Post update` tap and a newly sent DM clearing the bottom nav. `main` already cleared that nav, so no layout change. — `dart format --output=none --set-exit-if-changed .` clean; `dart analyze --fatal-infos` clean; `flutter test apps/demo/test` printed `All tests passed!` (33). — Open a ready PR. Do not merge. Do not deploy.
- **2026-12-25 17:25 CT** — Started K-pop regression guards (`Part of #216`, `Part of #212`) from `main` at `0759734`. — Branch `cursor/kpop-regression-guards-1a86`. Attach Media currently applies a sheet pick after `_openAttachMediaSheet` without checking `_snapshotGeneration`. — Write the failing widget tests, then the minimal generation guard and any `390×844` padding fix. Do not merge. Do not deploy.
- **2026-12-25 17:19 CT** — Wired `OrganizerSpotlightCard` onto `?preset=kpop-club` as the Listening Party / Comeback spotlight with an organizer-pinned host note (`Part of #212`). Other presets stay unchanged. — `dart format --output=none --set-exit-if-changed apps/demo` clean; `dart analyze --fatal-infos apps/demo` clean; `flutter test apps/demo/test` printed `All tests passed!` (32). — Open a ready PR. Do not merge. Do not deploy.
- **2026-12-25 17:13 CT** — Started wiring `OrganizerSpotlightCard` onto `?preset=kpop-club` (`Part of #212`) from `main` at `0759734` (`#213`/`#214`). — Branch `cursor/kpop-organizer-spotlight-522d`. — Add the spotlight card, keys, and widget/BDD tests. Do not merge. Do not deploy.
- **2026-12-19 16:15 CT** — PR `#176` Play now starts a playback surface for configured HTTPS sources, refreshes runtime on tenant config change, and resets playback when the lesson source changes. — `dart format --output=none --set-exit-if-changed` clean; `dart analyze --fatal-infos packages/refuge_course_video` clean; `flutter test packages/refuge_course_video/test` printed `All tests passed!` (29). — Push the fix and wait for CI. Do not merge. Do not publish live.
- **2026-12-19 14:32 CT** — `packages/refuge_course_video` 0.1.0 tests passed for `#151`: tenant isolation, URL building, invalid input, offline fallback, disabled tenants, and widget rendering. — `dart format --output=none --set-exit-if-changed` clean; `dart analyze --fatal-infos packages/refuge_course_video` clean; `flutter test packages/refuge_course_video/test` printed `All tests passed!` (24). — Open a ready PR. Do not merge. Do not publish live.
- **2026-12-19 14:25 CT** — Started `packages/refuge_course_video` 0.1.0 for `#151`: tenant registry, playback source, calm-media player, workspace/CI/Forgejo defaults. — Branch `cursor/refuge-course-video-151-cae8` from `main`. — Format, analyze, and tests, then open a ready PR. Do not merge. Do not publish live.
- **2026-12-06 22:49 CT** — #96 on `150b86d`: the package note no longer asks for a new Forgejo service or verify script. The privacy-scan row says the credential grep excludes `docs/` and is not a complete check. The demo web build confirms `#107` and `#108` are in the checkout first. `stretch_goals.md` was already a tracked link, so that list was left as written. — Read `infra/compose.yaml`, `infra/scripts/verify_forgejo_pub.sh`, and the CI credential grep before editing. — One push. Do not request a review. Do not merge. Do not deploy.
- **2026-12-06 22:36 CT** — Reconciled `#96` over `#110` (`5a06b96`) and `#116` (`2b69394`) after `#106` (`46c8d83`, closes `#15`) and `#103` (`9cf76b0`) merged and `#109`/`#93`/`#90` closed superseded. Applied remaining review accuracy fixes (`infra/compose.yaml`, tracked notes list, fallback host wording, Club Vertical B+ rubric, CI jobs list, and superseding `docs/plans/cursor-takeover.md` file-count limit). — GitHub MCP merge & status verification; no deploy. — Wait for CI on `#96`, then squash-merge (`Closes #40`) before reconciling `#115`.
- **2026-12-06 20:47 CT** — #96: five CLI notes in one commit, and main through #106 and #103 is merged so the branch is not conflicted. The live table date is Dec 6. The ratchet command passes `--lcov coverage/refuge_core.lcov`. The ticket rule and stretch goals use the same file-count rule of thumb. `refuge_ui` 0.1.0 is recorded as already in the tree. — Doc diff. The package files and the CI ratchet line were read before the wording changed. — One push, then one review. Do not deploy.
- **2026-12-06 15:08 CT** — Applied the docs-hub review on #96. File-count wording now matches in the ticket rule, `AGENTS.md`, and this handoff. #107 and #108 are on main; the live B+ check stays open because the demo has not been redeployed. The pub DNS step asks the owner for a missing record. — Doc diff only. — The owner re-runs the CLI review. Do not deploy.
- **2026-12-06 13:55 CT** — Merged current main into #96. #107 and #108 are already on main. Earlier privacy fixes stay in place. This docs pull request does not deploy. — `git merge-tree` against main was clean before this merge. — Wait for CI, then one CodeRabbit review.
- **2026-12-03 01:17 CT** — Addressed CodeRabbit feedback on #96: generalized private identifiers and local paths and corrected stale merge instructions. — Privacy scan clean; original nine-file scope retained. — Wait for fresh CI and review on the updated head.
- **2026-12-03 01:08 CT** — Reconciled docs PR #96 with `main` for #101; kept the nine-file docs slice and preserved the README backup links, Android/Test Lab records, and Patrol history. — Verified against `af10a21`. — Wait for fresh CI and CodeRabbit review before squash-merge.
- **2026-12-03 00:58 CT** — #73 merged as `af10a21`, adding R2 backup and restore tooling. — [Backup runbook](docs/wiki/Backups.md). — Tooling merge does not verify live R2 provisioning.
- **2026-12-03 00:53 CT** — #92 merged as `2ca1334` with three demo-shell Patrol journeys. — Commit on `main`. — This is test coverage, not new live-grade evidence.
- **2026-11-28 18:28 CT** — Rebase CI run 46206312731 failed in `packages-and-ratchet` while Gradle fetched Kotlin from Maven (HTTP 429). Infra, PowerSync, and the server job passed. Repushed to rerun. — Job log for 141169770657. — Wait for the new run. Do not merge.
- **2026-11-28 18:24 CT** — Rebased #92 onto main after #89 (`9cd6885`). Conflict was only the status log. Tool files stayed as merged. Not merged. — `git rebase origin/main`. — Push and wait for CI. Do not merge.
- **2026-11-28 17:44 CT** — Squash-merged #89 as `9cd6885`. CodeRabbit on `0e319a4` was clean and CI was green. `gh workflow run ftl.yml --ref main` returned HTTP 403, so no Test Lab run was started. — `gh pr view 89` state MERGED, merge `9cd6885`. — Stop. The owner dispatches `ftl.yml` on main.
- **2026-11-28 16:57 CT** — **5:00 PM sync, Never-Wonder `status.md` `LIVE WIP TL;DR` rule, `stretch_goals.md` refresh & cross-repo Dart LOC/token issues.** Updated `GEMINI.md`, `AGENTS.md`, and `.cursor/rules/ticket-bdd.mdc`; added `## 0. LIVE WIP TL;DR` to `status.md`; refreshed [`stretch_goals.md`](./stretch_goals.md) for 5:00 PM CT; filed Dart LOC/token issues (`refuge-demo#95`, `refuge#1040`, `refuge-club-demos#4`, `refuge-salesdemo#8`); created local `5pm_fresh_session_takeover_prompt.md` and pushed Docs Hub PR (`9 <= 10` files, `Part of #38, Closes #40`). — Issue creations + local link/privacy verification. — Squash-merge Docs Hub PR, then `#47` -> `#48` (Grade B+) -> Stretch.
- **2026-11-28 16:42 CT** — **Merged `#46` screenshot verified & portfolio hubs synced.** Visually inspected `46_after_reload.png` from merged live `#84` deployment (`Weekend CNC enclosure test fit` persisted cleanly above welcome post with crisp Material icons). Added [`demo_readiness_all_demo_grades.md`](./demo_readiness_all_demo_grades.md) and [`refuge_packages_status.md`](./refuge_packages_status.md), updated [`status.md`](./status.md), [`README.md`](./README.md), and [`28nov_pm_plan_and_status.md`](./28nov_pm_plan_and_status.md), and verified VPS `/tmp` has zero leftover deploy `.tgz` tarballs. — Maestro screenshot on merged `#84` + `ls /tmp` on VPS. — Push docs hub PR via GitHub MCP, then execute `#47` -> `#48` for Grade B+.
- **2026-11-28 16:36 CT** — Opened #92 for the three Patrol journeys (10 files, Closes #91). CodeRabbit CLI on `f6f2901` was clean. Not merged. — https://github.com/neiljaywarner/refuge-demo/pull/92 — Rebase onto main after #89.
- **2026-11-28 16:33 CT** — Three Patrol journeys share one robot: featured post and gathering, feed and profile, and the Show & Tell note that survives a fresh shell. The existing Test Lab target registers them. — `flutter test apps/demo/test` printed `All tests passed!` (15). `bash infra/scripts/verify_patrol_demo.sh` printed `demo patrol smoke wiring ok`. — Open the #91 pull request. Do not merge it.
- **2026-11-28 16:28 CT** — CodeRabbit on #88: `aapt2` and legacy `aapt` are chosen independently. A newer build-tools directory that has only `aapt2` no longer hides `aapt` in an older directory. — `dart test test/firebase_test_lab_support_test.dart` printed `All tests passed!` (15). — Push and wait for CI. Do not merge. The next CLI review slot is about 17:10 CT.
- **2026-11-28 16:21 CT** — CodeRabbit on #88: an aapt2 binary that cannot start no longer kills the runner. That probe's `ProcessException` falls through to legacy aapt. Neither probe yielding a package still refuses the upload. — `dart test test/firebase_test_lab_support_test.dart` printed `All tests passed!` (14). — Push and wait for CI. Do not merge. The owner re-runs the CodeRabbit CLI review.
- **2026-11-28 16:15 CT** — **Grade moves C -> B.** Squash-merged PR `#84` (`67ce03a`, `Closes #46`) after green 4-job CI and CodeRabbit review; deployed merged `#46` + `#74` Material icons web bundle to `refuge-vps:/opt/refuge-demo/sites/demo`. Added complete GitHub (48) & Maestro (10) MCP tool inventories in `28nov_pm_plan_and_status.md` and rules; all remote Git operations strictly use GitHub MCP tools (`create_branch`, `push_files`, `create_pull_request`, `merge_pull_request`). — PR `#84` (`67ce03a`), Maestro desktop & mobile screenshots green. — Verify merged `#46` live Maestro run, then `#47`.
- **2026-11-28 16:13 CT** — #88: the package check prefers `aapt2 dump packagename` and still reads `package: name='com.refugesite.demo'` when legacy aapt exits 1. The built APK icon is framework drawable `0x01080093` from `@android:drawable/sym_def_app_icon` (merged manifest line 32). No mipmap files. #74 did not change that manifest. — `dart test test/firebase_test_lab_support_test.dart` printed `All tests passed!` (12). — Open the pull request. Do not merge. The owner runs the CodeRabbit CLI review.
- **2026-11-28 14:41 CT** — Squash-merged #59 as `84ee7a0`. `.github/workflows/ftl.yml` is on main. Dispatch only, one device yogi API 37, rango API 36 if that device is rejected. — `git ls-tree origin/main .github/workflows/ftl.yml` shows the file. CI run 46184432680 was green on head `b08d5c1`. — Stop. The owner still sets the Google values before a dispatched run.
- **2026-11-28 14:06 CT** — Squash-merged #57 as `82f4814`. Rebased the manual Test Lab workflow onto that main. Dispatch only, one device yogi API 37, rango API 36 if that device is rejected. Not merged. — `git log -1 --oneline origin/main` is `82f4814`. `bash infra/scripts/verify_ftl_workflow.sh` printed `demo firebase test lab workflow ok`. — Wait for CI on #59. Do not merge it.
- **2026-11-28 13:59 CT** — CodeRabbit on #57: joining a relative PATH entry no longer deletes `..`, so a symlink parent stays intact. Lookup skips a PATH file that is not executable and continues. — `dart test test/firebase_test_lab_support_test.dart` printed `All tests passed!` (9). — Wait for CI, then squash-merge #57. Rebase the workflow pull request and do not merge it.
- **2026-11-28 13:33 CT** — CodeRabbit on #57: `'37' is not a valid OS version` now retries rango API 36. A relative PATH hit is returned as an absolute path so `patrol` still resolves when the build runs inside `apps/demo`. — `dart test test/firebase_test_lab_support_test.dart` printed `All tests passed!` (9). — Push and wait for CI. Do not merge.
- **2026-11-28 12:50 CT** — CodeRabbit on #57: a model-only or API-only rejection, and gcloud exit 18, now retry rango API 36. Executable lookup searches PATH before install paths. The Patrol milestone records the merge `2bb9146` at 12:40 CT. #57 stays open. — `dart test test/firebase_test_lab_support_test.dart` printed `All tests passed!` (9). — Push and wait for CI. Do not merge.
- **2026-11-28 12:45 CT** — Squash-merged #55 as `2bb9146`. Rebased the Test Lab runner onto that main. One device: yogi API 37. Not merged. — `git log -1 --oneline origin/main` is `2bb9146`. — Wait for CI on #57. The owner runs the CodeRabbit CLI review. Do not merge #57.
- **2026-11-28 12:32 CT** — Squash-merged #52 as `63ac07c`. Rebased the Patrol smoke onto that main. Host CI runs `flutter test apps/demo/test` so it does not load the device smoke. Not merged. — `git log -1 --oneline origin/main` is `63ac07c`. — Wait for CI on #55. The owner runs the CodeRabbit CLI review. Do not merge #55.
- **2026-11-28 12:29 CT** — CodeRabbit on #52: the Kotlin block does not stop `./gradlew help`. CI run 46170799737 configured `:app` and printed `BUILD SUCCESSFUL`. Flutter applies `kotlin-android` when `android.builtInKotlin=false`. The verifier now reads `sdk.dir` from an existing `local.properties` before it gives up. — Self-test printed `android sdk.dir lookup ok`. — Wait for CI, then squash-merge #52 and rebase the Patrol pull request. Do not merge Patrol.
- **2026-11-28 11:30 CT** — Squash-merged #50 as `73003ac`. Rebased #52 onto that main. The app module checks stay in the verifier next to `./gradlew help`. #52 is not merged. — `git log -1 --oneline origin/main` is `73003ac`. — Wait for CI on #52. The owner runs the CodeRabbit CLI review before any later merge.
- **2026-11-28 11:25 CT** — Shellcheck SC2034 rejected an unused `link` local in the flutter symlink self-test. That name is gone. — CI run 46170303257, job infra-validate. — Push and wait for a green run, then squash-merge #50.
- **2026-11-28 11:24 CT** — CodeRabbit on #50: a symlinked `flutter` was resolved from the link's directory. The verifier now follows `readlink` before taking the SDK parent, including relative links, and still accepts a direct executable. — Self-test printed `flutter sdk path resolution ok`. With `FLUTTER_ROOT` unset and `flutter` a symlink, `bash infra/scripts/verify_demo_android.sh` printed `demo android gradle project ok`. — Wait for CI, then squash-merge #50. Rebase #52 onto main. Do not merge #52.
- **2026-11-28 11:19 CT** — CodeRabbit on #50: Gradle 9 rejected a missing `:app`, and `git check-ignore` ignored tracked files. `include(":app")` is now conditional. The verifier uses `check-ignore --no-index` and runs `./gradlew help`. That step moved to the Flutter CI job. — Before the settings change, `./gradlew help` failed with `Configuring project ':app' without an existing directory is not allowed.` After it, the script printed `demo android gradle project ok` and `BUILD SUCCESSFUL`. — Push #50. Do not merge. The owner re-runs the CLI review.
- **2026-11-28 10:00 CT** — CI `flutter test apps/demo` loaded the Patrol smoke and died with "Unkown platform". The host job now runs `flutter test apps/demo/test`. The device smoke stays on `just patrol-android`. — Run 46162322197, job packages-and-ratchet. — Push this fix on #55, then cherry-pick it onto #57 and #59.
- **2026-11-28 09:58 CT** — Manual Firebase Test Lab workflow. Dispatch only. It skips with a clear message when `FTL_PROJECT_ID` or both auth methods are empty, and that skip exits 0. Workload Identity is preferred. The service-account secret is the fallback. Patrol CLI 4.8.0 and `just ftl` run only after the gate. — `bash infra/scripts/verify_ftl_workflow.sh` printed `demo firebase test lab workflow ok`. — Open the #58 pull request. The owner still has to create the neutral GCP project and the GitHub variables.
- **2026-11-28 09:57 CT** — Firebase Test Lab runner for the demo smoke. `just ftl-dry` prints the yogi API 37 command with the orchestrator and does not call gcloud. `just ftl-build` refuses to build until `FTL_PROJECT_ID` is set (exit 64). A rejected yogi/37 run retries rango/36 once. The device-platform backend is present and refuses to run. Guide is `docs/firebase_test_lab.md`. — `dart test test/firebase_test_lab_support_test.dart` printed `All tests passed!` (8). `just ftl-dry` with `FTL_PROJECT_ID=neutral-demo` printed the gcloud command and `Dry-run: did not call patrol or gcloud.` — Open the #56 pull request. Next is the manual workflow.
- **2026-11-28 09:55 CT** — Patrol 4.10 is on the demo app: runner, orchestrator, `MainActivityTest`, and one home smoke that looks for Northstar Maker Collective. `just patrol-doctor` and `just patrol-android` are in the justfile. Widget tests still pass on `patrol_finders` 3.x. No device run in this environment. — `bash infra/scripts/verify_patrol_demo.sh` printed `demo patrol smoke wiring ok`. `flutter test` in `apps/demo` printed `All tests passed!` (8). — Open the #54 pull request on top of #52. Next is the Test Lab runner.
- **2026-11-28 09:51 CT** — Android app module for `apps/demo`: application id and namespace `com.refugesite.demo`, launcher `MainActivity`, label Northstar Maker Collective. No launcher PNGs. Patrol is not in this slice. — `bash infra/scripts/verify_demo_android.sh` printed `demo android gradle project ok`. — Open the #51 pull request on top of #50. Next is Patrol.
- **2026-11-28 09:49 CT** — Android Gradle root for `apps/demo` is in the tree: settings, root build file, 2G Gradle heap, wrapper properties, `gradlew`, and the wrapper jar. The repo gitignore no longer hides those two wrapper files. The app module is not in this slice. — `bash infra/scripts/verify_demo_android.sh` printed `demo android gradle project ok`. — Open the #49 pull request. Next slice is the app module with application id `com.refugesite.demo`.
- **2026-11-28 09:20 CT** — Applied CodeRabbit's two notes on #43. The handoff names PR #43 as the merge. The 09:13 reload sits in the 9:00–10:00 hour. — Review on PR #43. — Squash-merge #43 when this commit's CI is green.
- **2026-11-28 09:13 CT** — The live home shows the space Show & Tell and the post "Quiet workspace setup for weekend electronics projects" on first paint. A reload shows the same text. Grade stays C. PowerSync and Postgres stayed up. — Screenshot of the demo host. The served `main.dart.js` hash matches the #43 build. — Request CodeRabbit on #43, then squash-merge. Direct messages are next after that merge.
- **2026-11-28 09:13 CT** — Ticket rule now says to create issues with the GitHub MCP server, not the GitHub web form. #42 is already open, so no new issue. Not committed. — `.cursor/rules/ticket-bdd.mdc`. https://github.com/neiljaywarner/refuge-demo/issues/42 — Keep showing one space and one post on the live home. Do not commit this rule edit in this pass.
- **2026-11-28 02:02 CT** — Opened #42. The live home paints "Loading the maker collective", then the offline shell. A visitor sees a call and a host, not a space or a post. GET /api/v1/snapshot is an empty demo payload. Grade stays C. — https://github.com/neiljaywarner/refuge-demo/issues/42 — Failing test, then show one space and one post. Do not tear the stack down.
- **2026-11-28 01:49 CT** — Squash-merged #35 as `77ab381` and closed #34. Grade stays C. The stack stayed up. — Live `bash infra/scripts/verify_powersync.sh --live` printed `powersync round ok c3d21541-2457-4d04-99ef-352565d89150`. CI `bash infra/scripts/verify_powersync.sh` printed `powersync round ok 423c53b0-4a9e-4bbe-ad85-19635e3b411c` on run 46122721883. — Next night work is spaces and posts. Do not tear the stack down.
- **2026-11-28 01:45 CT** — CodeRabbit reviewed #35. Applied the five notes: TCP readiness, encoded password in the compose URIs, `getOptional`, a first-sync deadline, and a 1GB slot WAL cap. The live database reloaded that cap. Postgres was not recreated. Grade stays C. — Review on PR #35. `SHOW` source is the configuration file, value 1024. — Wait for CI on this commit, then squash-merge #35. Do not tear the stack down.
- **2026-11-28 01:31 CT** — CI `powersync-proof` passed. The script waits until the demo database answers twice, so the init restart no longer fails the proof. Grade stays C. — `bash infra/scripts/verify_powersync.sh` printed `powersync round ok 9df80f54-6f5a-48ce-9765-2e3e4f8266e0` on run 46121403904. — Request CodeRabbit on the stable HEAD, then squash-merge #35. Do not tear the stack down.
- **2026-11-28 01:26 CT** — CI also printed `powersync round ok`, then failed while deleting root-owned npm files. Cleanup now keeps the proof's exit code. — PR #35. — Wait for that CI run and CodeRabbit before squash-merge.
- **2026-11-28 01:21 CT** — Self-hosted PowerSync proof passed against the demo Postgres. One offline `maker_messages` write, then a second client read the same row. Postgres was recreated so `wal_level` is logical; the data volume stayed. Caddy and both app servers stayed up. Grade stays C. — `bash infra/scripts/verify_powersync.sh --live` printed `powersync round ok c3d21541-2457-4d04-99ef-352565d89150`. — Open the #34 PR. CodeRabbit before squash-merge. Do not tear the stack down.
- **2026-11-28 01:18 CT** — Sales page cutoff is 9:45am CT wherever the night was told to stop that page at 8:00am CT. It may be built only after the neutral demo is live (space, post, direct message, reload) and only before 9:45am CT, and only if salesdemo.refugesite.com resolves. Neil registers it. Do not add DNS. Do not deploy until it resolves. — `stretch_goals.md`, `clock_hours_plan.md`, Waiting and the 01:04 and 01:12 lines in this file. `9:30am_check.md`, `1pm_resume.md`, and `demo-Readiness.md` had no sales-page time. — Keep building the neutral demo.
- **2026-11-28 01:18 CT** — Wake lock pid 23373 was killed (exit 143). Another 8-hour `caffeinate -dims -t 28800` is running as pid 24236. — `pgrep -lf caffeinate`. — Leave that one running.
- **2026-11-28 01:18 CT** — The shell-tied 8-hour caffeinate (pid 23373) exited. The one still running is pid 24236, `caffeinate -dims -t 28800`, parent pid 1, so a shell abort does not stop it. — `pgrep -lf caffeinate`. — Leave this one running.
- **2026-11-28 01:17 CT** — The first 8-hour caffeinate (pid 21620) had already exited. Started another: pid 23373, `caffeinate -dims -t 28800`. — `pgrep -lf caffeinate`. — Leave it running. Stay on the A- loop.
- **2026-11-28 01:16 CT** — Opened #34 for the required self-hosted PowerSync proof. One `maker_messages` row, one offline write, a second client read, demo token only, no cloud account. Grade stays C. This does not replace TLS or the thin shell. — https://github.com/neiljaywarner/refuge-demo/issues/34 — Run `bash infra/scripts/verify_powersync.sh`.
- **2026-11-28 01:15 CT** — Caffeinate was started for 8 hours (`caffeinate -dims -t 28800`, pid 21620). None was running, so this one was started. The clock now has actuals: 12:00–1:00 from the log, 1:00–2:00 in progress, and 2:00–9:00 not yet. The earlier plan stays below that section. — `pgrep -lf caffeinate`; `clock_hours_plan.md` Actual; `9:30am_check.md`. — Stay on the neutral feed. Do not start a second code change.
- **2026-11-28 01:14 CT** — Sales page cutoff is 9:45am CT, not 8:00. It still waits until the live demo can do a space, a post, a direct message, and a reload, and until `salesdemo.refugesite.com` resolves. Neil registers it. Do not add DNS. Do not deploy until it resolves. — `stretch_goals.md`, `clock_hours_plan.md`. — Keep building the A- loop.
- **2026-11-28 01:13 CT** — Appended Appendix AV and Appendix M to `status.md` after the sprint log. AV lists checks CI and the verify scripts already run. M lists live-host and morning-loop checks. The Marionette MCP server is not connected, so M uses the tool names from the Marionette skill docs. Neil runs those only if the tool is unavailable. — `status.md`. — Use Appendix AV for the scripted gates. Connect Marionette before the live-host screenshots.
- **2026-11-28 01:12 CT** — Morning target is A- on demo.refugesite.com: open a space, post in it, send a direct message to a seeded persona, and a reload shows the same rows via self-hosted PowerSync. No courses, no billing, no video. Northstar Maker Collective. bemademo keeps its own lower grade. Night order is spaces and posts, direct messages, seed, PowerSync proof, tests. Sales page only after that is live, only before 9:45am CT, and only if salesdemo.refugesite.com resolves. Neil registers it. Do not add DNS. Private-app v2 stays a later ceiling. Docs only. The questions note is gitignored and is not pasted here. — `demo-Readiness.md`, `stretch_goals.md`, `9:30am_check.md`. — Spaces and posts first.
- **2026-11-28 01:10 CT** — Searched issues Neil can see for demo.refugesite.com. No label has that name. No open issue was confident enough to start, and another session owns the feed and PowerSync, so no second code change. The questions file is gitignored: `questions_for-neil_and-stuff_to_pay_attentioun_to_from28Nov_middleOfnight.md`. Its body is not pasted here. — `gh search issues`; `git check-ignore` — Stay on the neutral feed. Do not start a second code change.
- **2026-11-28 01:04 CT** — Night target, in order: a fantastic neutral demo at demo.refugesite.com (generic community feed of channels and messages for Northstar Maker Collective; Discord-like in structure only; no Discord branding or private-app features), self-hosted PowerSync on the RackNerd box as that feed's sync (no cloud, no purchase), and strong tests with real-world and error-path coverage kept separate (do not lower the 85 baseline). A Flutter web sales page for salesdemo.refugesite.com only if that demo is genuinely in good shape before 9:45am CT; Neil registers the name; do not add DNS; do not deploy until it resolves. A v2 of the private dev site stays a later ceiling; do not copy that source here; belongv2demo is not in the DNS notes. Docs only. — `stretch_goals.md` and `clock_hours_plan.md`. — Build the feed. Another session owns the PowerSync service.
- **2026-11-28 01:03 CT** — wrote the B+ bar for four tracks and the Friday-night summary. PowerSync may start now that the shell responds: one table, one round, not done. Do not rip out TLS, the shell, or Maestro. — `demo-Readiness.md`, `summary_of_what_we_learned_friday_night.md`, `status.md`, `stretch_goals.md`, `clock_hours_plan.md` — next is still S4, and the sync proof is ahead of Forgejo and Firebase.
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
- **2026-11-28 00:11 CT** — Takeover started. The local checkout was already at `be11494`. Read wiki, ADRs, `infra/`, and issues #1, #3–#12, #15. — Local `main` matched `origin/main`. — Write the plan (done).

## WIP

- Draft PR `#149` (`#143` / `#142`) on `cursor/refuge-bdd-steps-4828`, rebased onto `main` at `5c7e0cc`. Do not merge from this pass. Do not deploy.
- Organizer/Member moderation preview PR (`Part of #212`) on `cursor/organizer-member-moderation-preview-15b9`. Do not merge. Do not deploy.
- `packages/refuge_course_video` playback fix on PR `#176` (`Part of #151`). Do not publish to the live Forgejo registry. This pull request does not deploy.
- Docs hub #96 has the Forgejo, privacy-scan, and pre-build checkout notes on top of `150b86d`. Waiting on CI for this commit. Do not merge it from this pass. This pull request does not deploy.
- #107 and #108 are on main. The live grade stays B until the demo is redeployed and the B+ check is run.
- Main includes #59's manual Test Lab workflow and #89's package-name fix. The
  Android manifest still uses the framework icon; no launcher PNGs were added.

## Waiting

- `#149`: CI on the rebased `refuge_bdd_steps` draft. Do not merge. Do not deploy.
- `#212`: CI on the Organizer/Member moderation preview PR. Do not merge. Do not deploy.
- `#151`: CI on the updated `refuge_course_video` PR `#176`. Do not merge. Do not publish live.
- #96: CI on the Forgejo, privacy-scan, and checkout notes. Do not merge from this pass. Live B+ stays open until the demo is redeployed.
- Test Lab's historical dispatch returned HTTP 403. A new run needs authorized
  dispatch and the configured project and identity documented in [the Test Lab guide](docs/firebase_test_lab.md).
- R2 backup provisioning and live off-box proof are separate from #73's tooling merge.
  See the [backup runbook](docs/wiki/Backups.md). Do not buy a bucket.
- Live VPS `pub.refugesite.com` safe-append and initial publish are separate from `#106`'s repo/CI merge (`docs/private_pub_registry.md`).
- The BEMA logo remains permission-gated (#7); private client source stays out of this repo.
- Forgejo and demo service keys stay in `.env` on the VPS and are never printed.

## Summary

Public MIT repo `neiljaywarner/refuge-demo`. Two hostnames on the existing RackNerd VPS: `demo.refugesite.com` (neutral) and `bemademo.refugesite.com` (BEMA colors later). `pub.refugesite.com` is for Forgejo. DNS A records for those names, plus a few reserved private-client hostnames, already point at the VPS. Private client work stays in a separate private repo.

See the [Saturday PM plan](28nov_pm_plan_and_status.md) for updated status hubs,
milestones, and verification checklists. The original slice order follows for reference:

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
| PS | Self-hosted PowerSync proof (#35, closes #34) | 2026-11-28 01:16 | 2026-11-28 01:49 | Done. One offline write, second client read. |
| SP | Visible space and post (#42) | 2026-11-28 02:02 | 2026-11-28 09:22 | #43 merged as `f087d96`. |
| AG | Demo Android Gradle root (#49) | 2026-11-28 09:49 | 2026-11-28 11:28 | #50 merged as `73003ac`. |
| AA | Demo Android app module (#51) | 2026-11-28 09:51 | 2026-11-28 12:35 | #52 merged as `63ac07c`. |
| PT | Demo Patrol smoke (#54) | 2026-11-28 09:55 | 2026-11-28 12:40 | #55 merged as `2bb9146`. |
| FTL | Demo Test Lab runner (#56) | 2026-11-28 09:57 | 2026-11-28 14:06 | #57 merged as `82f4814`. |
| FW | Manual Test Lab workflow (#58) | 2026-11-28 09:58 | 2026-11-28 14:41 | #59 merged as `84ee7a0`. |
| M-46 | **Grade B:** Visitor post + reload persistence (`PR #84`, Closes `#46`) | 2026-11-28 09:53 | 2026-11-28 16:15 | Done (`67ce03a`) |
| AP | aapt package check (#88) | 2026-11-28 16:12 | 2026-11-28 17:44 | #89 merged as `9cd6885`. |
| PJ | Demo Patrol journeys (#91, PR #92) | 2026-11-28 16:33 | 2026-12-03 00:53 | #92 merged as `2ca1334`. |
| S4 | Backups and restore test | | 2026-12-03 00:58 | #73 tooling merged; live off-box proof not verified here. |
| M-47 / M-48 | Workshop Notes (#47) + persistent DMs (#48) | 2026-12-03 | 2026-12-04 | #107 (`a54ae87`) & #108 (`ba2d9b2`) merged; deploy pending. |
| S10–S11 | Forgejo 15 private Pub registry + `refuge_ui 0.1.0` | 2026-12-03 | 2026-12-06 | #102 (`730231c`) & #106 (`46c8d83`, closes #15) merged; VPS append pending. |
| C1 | Shared club backend (`#82`, `#83`) | 2026-12-03 | 2026-12-06 | #103 (`9cf76b0`) merged; `#90`/`#93` closed superseded. |
| DX | Split `just` gates & CodeRabbit generated filters | 2026-12-04 | 2026-12-06 | #110 (`5a06b96`) & #116 (`2b69394`) merged. |
| S5–S9, S12 | Seed, reset, token, BEMA app, Forgejo registry publish & consume | | | Waiting |

## FAQ

**Is it safe to switch to Composer 2.5 slow?** Mechanical slices only. Keep SSH, secrets, Firebase, and merges on Grok. Point any model at this file and `.cursor/rules/` first.

**What if the new model only sees `main`?** The plan and this file are on `main` as of #20 (`f6d5c08`).

**Can it start S1 immediately?** S1 is done. Both HTTPS hosts returned HTTP/2 200 after the reboot. `.env` stayed mode 600 and was not printed.

**What is already done?** Hosting scripts, wiki, per-app databases, fallback HTML, `refuge_core`, `refuge_ui`, Forgejo CI/CLI (`#106`), club backend (`#103`), `#47`/`#48` on `main`, live TLS, and the neutral shell served on `demo.refugesite.com`. `bemademo` still serves the placeholder. Do not redo PRs `#13` and `#16`–`#24`.

**Where does BDD fit?** New behavior gets a Gherkin scenario and a `patrolWidgetTest` or a verify script in the same PR as the code. Ticket number goes in the commit.

**Why is bemademo after Forgejo in the ADRs but before it here?** Neil reordered the takeover: colors first (path dependency), registry in S10–S11, switch bemademo to the registry in S12.

**What about private client work?** Not in this repo. It is tracked in a separate private repo.

## Troubleshooting

**A Markdown link points to a local note.** Link only to tracked files; use
backticks for the names of untracked notes.

**`git pull` says already up to date but the plan file is missing.** Pull `main`. The plan landed in #20 (`f6d5c08`).

**CI fails the secret / origin-IP grep.** Remove the VPS address, email addresses, and home-directory paths from the diff. Issue text on GitHub can mention the public IP; this repo's files cannot.

**`docker compose up` exits on a missing variable.** `/opt/refuge-demo/.env` is missing or a required key is empty. Create it on the VPS from `infra/.env.example` with generated values. Do not print the file. Do not commit it.

**HTTPS curl fails certificate checks.** Confirm the Caddy container is running and ports 80 and 443 answer. Read `docker compose logs caddy`. Do not change `ufw` or `sshd`. If the box wants a reboot, stop and ask Neil.

**Coverage ratchet fails.** Add tests or drop untested lines. Do not lower `.coverage_baseline`. Do not set a 100% gate. The CI job on `main` runs `dart test` for `refuge_core` and does not yet invoke the ratchet; S3 wires the ratchet in without a 100% gate.

**A slice grows past about 10 files.** About 10 files per pull request is a rule of thumb. Readable, reviewable pull requests are the goal. A cohesive larger pull request is allowed when its description states the reason. Split a slice that mixes unrelated work. (This supersedes the older hard 10-file limit in `docs/plans/cursor-takeover.md`.)

**`flutter build apk` says it cannot find `gradlew`.** The repo gitignore used to hide `apps/demo/android/gradlew` and the wrapper jar. Those two paths are un-ignored. Do not delete the negation lines at the bottom of the Android section in `.gitignore`.

**Next model edits DNS, adds a logo, or merges a repo other than this one.** Stop. Merging a green PR on `neiljaywarner/refuge-demo` is expected.
