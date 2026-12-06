# 3 Dec status

## TLDR
`demo.refugesite.com` stays **Grade B** (**B+ pending CI** after merge/deploy). Composer opened **PR #107** (`#47`: Workshop Notes + three seeded members on first paint) and **PR #108** (`#48`: `DemoDirectMessage` + `DemoLocalStore` DMs surviving reload); local widget/core tests pass on both branches. **M0b** (`PR #106`) remains Agent 1. Did not verify live browser on `demo.refugesite.com` this pass.

## Now
- Grade: **B** (B+ pending CI + merge + deploy)
- Last updated: 2026-12-03T23:55:00-06:00
- WIP: —
- Waiting on: Owner squash-merge **#107** + **#108** and deploy `demo.refugesite.com`
- ETA: B+ on live URL after deploy (~15m owner-side)
- Start: 2026-12-03T23:36:00-06:00
- End: 2026-12-03T23:55:00-06:00

## Next 3 mini-milestones
1. Open **#47** PR (Workshop Notes + Maya/Alex/Priya on first paint) with widget/core tests green locally.
2. Open **#48** PR (`DemoDirectMessage` + `DemoLocalStore` DM persistence + reload tests).
3. Both PRs **CI green** → owner squash-merge → live deploy → claim **B+** on `demo.refugesite.com`.

## Tracks
### M0b / #96 (Agent 1)
**M0a** (`PR #102`) merged (`730231c`). **M0b** (`PR #106` — Forgejo 15 `pub.refugesite.com` + `tool/forgejo_pub_cli.dart`, `Closes #15`): **4/5 CI PASS**; only `dart format tool/forgejo_pub_cli.dart` + CodeRabbit feedback before squash-merge. Do **not** touch `PR #106` from Composer track. **#96** docs hub: owned by Agent 1 (`dirty`/CI fail).

### Demo grade #47 / #48 (Composer)
- **Grade:** B (**B+ pending CI** — both features implemented + local tests pass; not live until merge/deploy)
- **WIP:** CI poll **#107**, **#108**
- **Waiting on:** GitHub Actions
- **ETA:** merge after dual green CI
- **Start:** 2026-12-03T23:36:00-06:00
- **End:** —
- **Last updated:** 2026-12-03T23:50:00-06:00
- **PR URLs:** [#107](https://github.com/neiljaywarner/refuge-demo/pull/107) (`#47`, 7 files), [#108](https://github.com/neiljaywarner/refuge-demo/pull/108) (`#48`, 6 files)
- **CI:** **green** on [#107](https://github.com/neiljaywarner/refuge-demo/pull/107) and [#108](https://github.com/neiljaywarner/refuge-demo/pull/108) (4/4 jobs each, CodeRabbit skipped)

### refuge-powersync-demo M1–M5 (Agent 3)
Owned by Agent 3. Public MIT repo **does not exist yet**. **M1a**–**M5** queued after **M0b** live publish. Zero Supabase, zero MongoDB; Postgres-backed PowerSync OE + pure-Dart gateway per issue **#101** blueprint.

## Demo Grades & % Complete

| Demo / Track | Current Grade | Target | % Complete | What's Left |
| :--- | :---: | :---: | :---: | :--- |
| **`demo.refugesite.com`** | **B** | **B+** | **~78%** | **PR #107** + **#108** CI/merge/deploy; Maestro proof post-deploy |
| **`pub.refugesite.com` (`#15`)** | M0a done / M0b WIP | A | 75% | Agent 1: `PR #106` format + merge + VPS append |
| **`refuge-powersync-demo`** | Pre-M1 | A | 0% | Agent 3: M1–M5 |
| **`salesdemo.refugesite.com`** | B- | B+ | 65% | Pricing copy + PR #6 threads |

## Gates
- 2026-12-06 13:55 CT — `just format`, `just analyze`, `just test`, and `just status` are in the justfile. About 10 files is a review habit, not a hard cap. — The recipes are the diff in `justfile` and `.cursor/rules/demo-gates.mdc`. — This pull request does not deploy.