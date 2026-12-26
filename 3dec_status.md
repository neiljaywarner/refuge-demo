# 3 Dec status

## TLDR
Safety and K-pop usability polish (`Closes #245`, `Closes #242`) is ready for review. UTC audit stamps, namespaced hide IDs, DM rejection feedback, duplicate-report guard, dismiss sync, and countdown aligned to the loaded gathering. Local format, analyze, and tests passed. This slice does not deploy or re-grade the live host.

## Now
- Grade: unchanged (`B` in docs; no deploy)
- Last updated: `2026-12-26T06:47:00-06:00`
- WIP: `cursor/safety-kpop-polish-bca4` for `#245` and `#242`
- Waiting on: CI after the ready PR opens
- ETA:
- Start: `2026-12-26T06:45:00-06:00`
- End: `2026-12-26T06:47:00-06:00`

## Next 3 mini-milestones
1. Open the ready PR for `#245` and `#242`.
2. Wait for CI. Do not deploy.
3. Live Maestro against deployed hosts stays a later check.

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