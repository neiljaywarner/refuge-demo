# 3 Dec status

## TLDR
#107 and #108 are on `main`. This pull request does not deploy or reload the live host, and it does not re-grade that host. **M0b** (`PR #106`, `Closes #15`) treats a second Forgejo publish as success only when the registry already lists that version.

## Now
- Grade: unchanged here (no live check)
- Last updated: 2026-12-06T13:55:00-06:00
- WIP: Forgejo verify idempotency on PR #106
- Waiting on: CI for #106, then one CodeRabbit review
- ETA: after that CI run
- Start: 2026-12-06T13:51:00-06:00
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