# 3 Dec status

## TLDR

The public PowerSync demo is Pre-M1, about 5% complete. `neiljaywarner/refuge-powersync-demo` and issues #1–#5 exist, and M1a is being opened. Agent 1 still owns refuge-demo #106 and #96. Agent 2 still owns #47 and #48. This track is not blocked on a live VPS. Forgejo packages are not assumed public, so CI falls back to an ephemeral Forgejo publish proof. ETA for the M1 pull requests is this session. No M2–M5 proof has run.

## Now

- Grade: Pre-M1
- Last updated: 2026-12-03T23:45:00-06:00
- WIP: Agent 3 writing the M1a skeleton on `refuge-powersync-demo`
- Waiting on: M1a pull request to open
- ETA: M1a and M1b pull requests in this session
- Start: 2026-12-03T23:34:00-06:00
- End: open

## Next 3 mini-milestones

1. Open M1a and M1b on `refuge-powersync-demo` (issue #1).
2. Open M2: Postgres 16, PowerSync Open Edition with `storage: type: postgresql`, and the pure-Dart gateway (issue #2). The Docker proof runs only when the image pulls.
3. Open M3–M5 (client, Sanctuary UI, Maestro flow). Maestro execution is `[REQUIRES LOCAL MAC]`.

## Tracks

### M0b / #96 (Agent 1)

Owned by Agent 1. This branch does not modify pull requests #106 or #96.

### Demo grade #47 / #48 (Agent 2)

Owned by Agent 2. This branch does not implement #47 or #48.

### refuge-powersync-demo M1–M5 (Agent 3)

- Grade: Pre-M1
- WIP: public repo and issues #1–#5 created; M1a not opened yet
- Waiting on: first code pull request
- ETA: M1 pull requests this session
- Start: 2026-12-03T23:34:00-06:00
- End: open
- Last updated: 2026-12-03T23:45:00-06:00
- Repo: https://github.com/neiljaywarner/refuge-powersync-demo
- PRs: none yet
- Done: public repository and five milestone issues. MIT license is local and not pushed yet.
- Stubbed: M1 code is local only. M2–M5 are not started. No proof command has passed.

## Demo Grades & % Complete

| Demo / Track | Grade | % | Notes |
| :--- | :--- | ---: | :--- |
| demo.refugesite.com (#47 / #48) | owned by Agent 2 | — | Not touched on this branch |
| pub.refugesite.com / M0b (#106 / #96) | owned by Agent 1 | — | Not touched on this branch |
| refuge-powersync-demo | Pre-M1 | 5% | Repository and issues only. No milestone proof has run. |
