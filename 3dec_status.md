# 3 Dec status

## TLDR
`#118` (`55ac1298`) and `#119` (`3233ea8b`, `Closes #114`) are merged on `main`. This PR (`feat/112a-cross-tenant-isolation-ci`, `Part of #112`) adds flavor-isolated seeds, a PowerSync-aligned `POST /api/v1/sync/batch` endpoint, pure-Dart cross-tenant isolation tests, and Postgres/`powersync_storage`/`powersync_role` isolation checks in CI `server-and-isolation`. It does not deploy or re-grade the live host.

## Now
- Grade: unchanged here (`B` in docs; Dec 4 live check in `#101` comment `7407665285` recorded `A-`; no deploy)
- Last updated: `2026-12-08T22:41:00-06:00`
- WIP: `#112` PR 1 (`feat/112a-cross-tenant-isolation-ci`, `Part of #112`)
- Waiting on: 6/6 CI (`server-and-isolation` Docker proof) + 1 CodeRabbit CLI review, then squash-merge
- ETA: ~25m
- Start: `2026-12-08T22:31:00-06:00`
- End:

## Next 3 mini-milestones
1. Merge `feat/112a-cross-tenant-isolation-ci` (`Part of #112`) after CI + 1 clean CodeRabbit review.
2. Land `#112` PR 2 (`feat/112b-per-tenant-feature-toggle`) enforcing 3-layer per-tenant toggles (`403` batch/route gate + UI + sync stream).
3. Redeploy `demo` to verify `#107`/`#108` live at Grade `B+` and finish Club UI (`#82`/`#83`).

## Tracks
### M0b / #96 (`#106`, `#40`, `#114` Merged)
**M0a** (`#102`, `730231c`), **M0b** (`#106`, `46c8d83`, `Closes #15`), **M-Clubs** (`#103`, `9cf76b0`), **M-Docs** (`#96`, `de2cecb`, `Closes #40`), and **`#114`** (`#119`, `3233ea8b`) are all merged on `main`. Live VPS Forgejo append & publish steps stay manual on `refuge-vps`.

### Demo grade #47 / #48 (`#107` & `#108` Merged)
#107 and #108 are on `main`. This pull request does not deploy the live host.

### refuge-powersync-demo M1–M5
Public MIT repo `neiljaywarner/refuge-powersync-demo` is at `main` (`e3be8d15`) with M1a (`#58`), M1b (`#7`), and `#9` preprod deploy pack merged. `#59` (replaces `#57`) & clean `#10` M2 replacement active.

## Demo Grades & % Complete

| Demo / Track | Current Grade | Target | % Complete | What's Left |
| :--- | :---: | :---: | :---: | :--- |
| **`demo.refugesite.com`** | **B** *(A- Dec 4 `#101`)* | **B+** | **~88%** | `#107`/`#108`/`#114` on `main`; awaiting `#112` + redeploy + live check. |
| **`pub.refugesite.com` (`#15`)** | **M0b Merged** | A | 90% | `#106` merged (`46c8d83`); live VPS Caddy append & publish remain. |
| **`refuge-powersync-demo`** | **M1b + `#9`** | A | 45% | `#59` + M2 (`#10` replacement) -> `#11` -> `#12` -> `#47`–`#51` & `#52`–`#56` |
| **`salesdemo.refugesite.com`** | B- | B+ | 65% | Pricing copy (`#60`) + PR `#6` threads |