# 3 Dec status

## TLDR
`#96`, `#103`, `#106`, `#107`, `#108`, `#110`, and `#116` are on `main` (`de2cecb`). This pull request enforces `#114` Dart style (100-char lines, expression bodies, dot shorthands on changed files) on `style/114-enforcement` (superseding `#115`). It does not deploy or re-grade the live host.

## Now
- Grade: unchanged here (`B` in docs; Dec 4 live check in `#101` comment `7407665285` recorded `A-`; no deploy)
- Last updated: `2026-12-07T22:52:00-06:00`
- WIP: `#114` Dart style enforcement on `style/114-enforcement`
- Waiting on: CI + 1 CodeRabbit review, then squash-merge
- ETA: ~10m
- Start: `2026-12-07T22:50:00-06:00`
- End:

## Next 3 mini-milestones
1. `forgejo-pub-proof` passes on #106.
2. One clean CodeRabbit review, then squash-merge. Do not deploy.
3. Leave overlapping club pull requests #90, #93, and #103 open for the owner.

## Tracks
### M0b / #96 (Agent 1)
**M0a** (`PR #102`) merged (`730231c`). **M0b** (`PR #106`, `Closes #15`): the verify step's second publish is idempotent when the registry already lists the version. This pull request does not deploy. **#96** is mergeable aside from a fresh review.

### Demo grade #47 / #48 (Composer)
#107 and #108 are on `main`. This pull request does not deploy the live host.

### refuge-powersync-demo M1–M5 (Agent 3)
Owned by Agent 3. Public MIT repo **does not exist yet**. **M1a**–**M5** queued after **M0b** live publish. Zero Supabase, zero MongoDB; Postgres-backed PowerSync OE + pure-Dart gateway per issue **#101** blueprint.

## Demo Grades & % Complete

| Demo / Track | Current Grade | Target | % Complete | What's Left |
| :--- | :---: | :---: | :---: | :--- |
| **`demo.refugesite.com`** | **B** | **B+** | **~78%** | #107 and #108 are on main. This pull request does not deploy. |
| **`pub.refugesite.com` (`#15`)** | M0a done / M0b WIP | A | 75% | #106 verify idempotency, then review. No live reload in this pull request. |
| **`refuge-powersync-demo`** | Pre-M1 | A | 0% | Agent 3: M1–M5 |
| **`salesdemo.refugesite.com`** | B- | B+ | 65% | Pricing copy + PR #6 threads |
