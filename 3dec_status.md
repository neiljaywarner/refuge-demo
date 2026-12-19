# 3 Dec status

## TLDR
`packages/refuge_video_call` 0.1.0 is a tenant-neutral group-call package (`Closes #150`): config and theme tokens, a token-provider callback, a feature gate that skips client construction when calls are off, lobby and control-bar widgets, and Mocktail tests with no live credentials. This pull request does not publish to Forgejo and does not deploy.

## Now
- Grade: unchanged (`B` in docs; no deploy)
- Last updated: `2026-12-19T03:12:00-06:00`
- WIP: PR [#172](https://github.com/neiljaywarner/refuge-demo/pull/172) for issue `#150` (`cursor/refuge-stream-150-58b1`)
- Waiting on: CI on PR #172 after CodeRabbit fixes. Do not publish from this PR.
- ETA:
- Start: `2026-12-18T21:04:00-06:00`
- End:

## Next 3 mini-milestones
1. Land PR #172 (`Closes #150`) after CI is green. Do not publish from that PR.
2. Publish `refuge_video_call` to the private pub registry in a later slice.
3. Redeploy `demo` to verify `#107`/`#108` live at Grade `B+`.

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