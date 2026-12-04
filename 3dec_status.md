# 3 Dec status

## TLDR
`demo.refugesite.com` remains **Grade B** until **#47** and **#48** land on `main` and deploy. **M0a** is merged; **M0b** (`PR #106`) is owned by Agent 1 (format fix only). Composer track is implementing **#47** (Workshop Notes + three seeded members on first paint) and **#48** (reload-persistent DMs) in fresh worktrees from `origin/main`, each PR capped at ≤10 files. **B+** is not claimed until both PRs are green in CI and verified locally.

## Now
- Grade: **B** (`demo.refugesite.com`; B+ pending #47 + #48)
- Last updated: 2026-12-03T23:40:00-06:00
- WIP: Composer **#47** implementation + PR; **#48** queued next
- Waiting on: —
- ETA: ~45m for both PRs open with CI polled
- Start: 2026-12-03T23:36:00-06:00
- End: —

## Next 3 mini-milestones
1. Open **#47** PR (Workshop Notes + Maya/Alex/Priya on first paint) with widget/core tests green locally.
2. Open **#48** PR (`DemoDirectMessage` + `DemoLocalStore` DM persistence + reload tests).
3. Both PRs **CI green** → owner squash-merge → live deploy → claim **B+** on `demo.refugesite.com`.

## Tracks
### M0b / #96 (Agent 1)
**M0a** (`PR #102`) merged (`730231c`). **M0b** (`PR #106` — Forgejo 15 `pub.refugesite.com` + `tool/forgejo_pub_cli.dart`, `Closes #15`): **4/5 CI PASS**; only `dart format tool/forgejo_pub_cli.dart` + CodeRabbit feedback before squash-merge. Do **not** touch `PR #106` from Composer track. **#96** docs hub: owned by Agent 1 (`dirty`/CI fail).

### Demo grade #47 / #48 (Composer)
- **Grade:** B (B+ pending both features + CI)
- **WIP:** `#47` branch `feat/47-workshop-notes-people` in `/Users/neil/dev/refuge-demo-47c`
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
| **`pub.refugesite.com` (`#15`)** | M0a done / M0b WIP | A | 75% | Agent 1: `PR #106` format + merge + VPS append |
| **`refuge-powersync-demo`** | Pre-M1 | A | 0% | Agent 3: M1–M5 |
| **`salesdemo.refugesite.com`** | B- | B+ | 65% | Pricing copy + PR #6 threads |