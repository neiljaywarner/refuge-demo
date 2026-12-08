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
1. Merge `#114` Dart style enforcement PR (`#118`, `style/114-enforcement`) after CI & review fixes.
2. Land repo-wide `#114` Dart apply pass (`style/114-apply-dart-310`, `Closes #114`).
3. Land `#112` white-label isolation CI test & 3-layer per-tenant toggle PRs (after `#103`/`#106` already merged).

## Tracks
### M0b / #96 (`#106` & `#40` Merged)
**M0a** (`#102`, `730231c`), **M0b** (`#106`, `46c8d83`, `Closes #15`), **M-Clubs** (`#103`, `9cf76b0`), and **M-Docs** (`#96`, `de2cecb`, `Closes #40`) are all merged on `main`. Live VPS Forgejo append & publish steps stay manual on `refuge-vps`.

### Demo grade #47 / #48 (`#107` & `#108` Merged)
#107 and #108 are on `main`. This pull request does not deploy the live host.

### refuge-powersync-demo M1–M5
Public MIT repo `neiljaywarner/refuge-powersync-demo` is live at `main` (`65dd342`) with M1 + `#9` preprod deploy pack merged and Stack A/B active. Zero Supabase, zero MongoDB; Postgres-backed PowerSync OE + Serverpod alignment (`#33`).

## Demo Grades & % Complete

| Demo / Track | Current Grade | Target | % Complete | What's Left |
| :--- | :---: | :---: | :---: | :--- |
| **`demo.refugesite.com`** | **B** *(A- Dec 4 `#101`)* | **B+** | **~85%** | `#107`/`#108` on `main`; awaiting redeploy + live check + `#114`/`#112`. |
| **`pub.refugesite.com` (`#15`)** | **M0b Merged** | A | 90% | `#106` merged (`46c8d83`); live VPS Caddy append & publish remain. |
| **`refuge-powersync-demo`** | **M1 + `#9`** | A | 40% | Stack A (`#45` fix, `#7`, `#10`–`#12`, `#47`–`#51`) & Stack B (`#52`–`#56`, `#35`–`#38`) |
| **`salesdemo.refugesite.com`** | B- | B+ | 65% | Pricing copy (`#60`) + PR `#6` threads |
