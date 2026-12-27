# 3 Dec status

## TLDR
Opt-in self-serve club sandbox (`Part of #212`): first verified sign-in can become Organizer only when `CLUB_DEMO_SELF_SERVE_BOOTSTRAP=true`, plus a guarded daily reset script. Default bootstrap stays the configured email. Local tests passed. This slice does not deploy.

## Now
- Grade: unchanged (`B` in docs; no deploy)
- Last updated: `2026-12-26T18:28:00-06:00`
- WIP: Open a ready PR for the self-serve demo sandbox (`Part of #212`)
- Waiting on: CI. Do not merge from this pass.
- ETA:
- Start: `2026-12-26T18:18:00-06:00`
- End: `2026-12-26T18:28:00-06:00`

## Next 3 mini-milestones
1. Open a ready PR for the sandbox slice.
2. Wait for CI. Do not merge from this pass.
3. Live deploy and enabling the opt-in flag stay a later manual step.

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