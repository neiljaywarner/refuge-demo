# Gemini 4 Neon — pre-execution planning

Answer these **before** writing product code. Planning only. Do not deploy or edit DNS. The coding agent squash-merges green PRs on this repo so later slices can start.

Repo: `neiljaywarner/refuge-demo`. Plan: `docs/plans/cursor-takeover.md`. Handoff: `28nov_1218am_status_and_progress.md`.

## ETA (night of 28 Nov, about 00:33 CT)

Use **Grok 4.7**, not Composer 2.5, for this session. Neil would rather spend the weekly pool than have a cheaper model touch the VPS, Firebase, or production.

Caffeinate **4 hours**. In that window the realistic landing is S1 (live TLS, or a written blocker if the box wants a reboot), then the neutral Flutter shell and a Maestro smoke of whatever URL actually responds. Seed, reset, token, BEMA, Forgejo, package 0.2, and a repo-wide 98% harness do not fit.

The $100/month Super plan is 15x Plus, one weekly pool shared with Grok, and Cursor does not publish the pool size in tokens or dollars ([pricing](https://cursor.com/pricing), [models](https://cursor.com/docs/models-and-pricing)). A 4-hour Grok agent session is a large single-day draw. If the usage page is already high this week, this night can empty the pool. That is an accepted trade. Composer 2.5 is several times cheaper at list rate and is the wrong model for secrets, SSH, and the live sites.

Working decisions already locked so overnight work does not stall. Override them only if a P0 answer shows they are unsafe.

| Topic | Locked for tonight |
| --- | --- |
| Next step | S1, bring the existing compose stack up. Then a thin neutral Flutter shell. |
| Real-Refuge port | Not tonight. Sign-in, feed, profile, and one call can wait for a later slice. |
| New hostname | Do not add one. DNS stays as it is. |
| BEMA | Colors only, after the neutral shell. One feature when that slice starts: a fictional weekly reading prompt that the neutral demo does not show. No logo. |
| Packages | Stay on `refuge_core` 0.1.0 until a real client exists. No 0.2 publish tonight. |
| Firebase | Project id `refugedemo` is taken globally and is not on this account. Use a new id `refuge-demo-dev` if it is free. `bemademo` already exists. Email/password only. Do not touch Selah or the Belong production project. |
| Auth in the app | Serverpod persona session (issue #10) remains the demo mint. Firebase email/password is a separate demo project, not a second login on the public skeleton tonight. |
| Backups | Stub off-box upload. Do not buy B2 or R2. |

## P0

1. Is S1 still the right first step, given port 443 was closed the last time it was checked?
2. Which behaviors are the smallest Refuge-like demo (sign-in, feed, profile, one call), and which Belong production behaviors stay out?
3. Does email/password on `refuge-demo-dev` and `bemademo` conflict with the Serverpod persona mint in ADR-008? If yes, which one ships first?
4. Name the single BEMA-only feature. Colors are already `#222222`, `#2A2A2A`, `#FFFFFF`, `#DC2626`. No logo.
5. Is `refuge_core` 0.2 plus `refuge_ui` enough, or is a third package required before bemademo?

## P1

6. Which test layer belongs on which slice: `bdd_widget_test` Gherkin, `patrolWidgetTest`, `package:test`, `verify_*.sh`, Maestro YAML, Patrol on a device? See the ladder in the handoff.
7. Where should an old-vs-new technique comparison and a prevented-bug count be written so private Belong data never enters this public repo?
8. What should pick B2 vs R2 later, without buying a bucket now?

## Do not do

Production Belong site or Firebase. DNS, apex, or wildcard. Reboot. Purchases. Secrets, PII, or passwords in git. BEMA logo. Private client work in this repo. Merging any repo other than this one.
