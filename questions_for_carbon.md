# Gemini Carbon — post-execution review

Read this **after** the night's slices have been attempted. About five hours. Answer under each question. Do not start new features. Do not touch production. The coding agent was told to squash-merge green PRs on this repo; check that it did, and that it did not merge any other repo.

Repo: `neiljaywarner/refuge-demo`. Evidence: `28nov_1218am_status_and_progress.md` (newest log first), open PRs, and CI.

## P0 — what actually shipped

1. What letter grade does the night deserve against the one-hour spike and against the locked plan in `gemini_4_neon.md`?
2. Do `https://demo.refugesite.com` and `https://bemademo.refugesite.com` answer with a valid certificate? Paste the status line only, not the server address.
3. Which slices have a merged or open PR, a verify command that passed, and a Gherkin or `verify_*.sh` proof? Which slices were only described?
4. Did CI stay green, and did `.coverage_baseline` stay at or above 85 without a 100% gate?
5. Did any diff add PII, a password, a token, a home-directory path, or the VPS address? If yes, name the file and say to remove it.
6. Is the neutral demo still free of BEMA colors, church framing, and Belong production data?
7. If bemademo shipped: are the four colors right, is the not-affiliated note visible, and is the logo absent? Did the one reading-prompt feature stay off the neutral app?
8. Which Firebase projects were changed? Confirm Selah and the Belong production project were not.

## P1 — quality of the technique

9. Did UI work start from a `.feature` file and a `bdd_widget_test` or `patrolWidgetTest`, or was the scenario written after the widget?
10. What did Maestro or Patrol actually run, and which bugs did that catch that widget tests missed?
11. Are issue comments and PR bodies free of secrets, and does each PR say `Part of #N` or `Closes #N`?
12. What must Bruce review before any production Belong change? List only the demo evidence, not a deploy plan.

## P2 — if time remains

13. What should the next three slices be, in order, each with one verify command?
14. Did the handoff's tool ladder match the tools the agent actually used?

## Out of scope

New product work, DNS edits, a reboot, a bucket purchase, logo assets, private client work, merging, and printing `.env`.
