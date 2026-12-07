# Evening Order & Stretch Goals (`stretch_goals.md`)

> **Live Trackers:** [Live Sprint Tracker (`status.md`)](./status.md) · [Saturday PM Plan & Status (`28nov_pm_plan_and_status.md`)](./28nov_pm_plan_and_status.md) · [All Demo Grades (`demo_readiness_all_demo_grades.md`)](./demo_readiness_all_demo_grades.md) · [Packages & Modules (`refuge_packages_status.md`)](./refuge_packages_status.md) · [Live Handoff (`28nov_1218am_status_and_progress.md`)](./28nov_1218am_status_and_progress.md)
> *(Tracked `clock_hours_plan.md` is in git; historical overnight scratch notes `demo-Readiness.md`, `9:30am_check.md`, and `1pm_resume.md` remain local/untracked.)*

**Historical Snapshot:** `2026-11-28 16:50 CT` (`America/Chicago`) · **Reconciliation Updated:** `2026-12-06 22:36 CT`

## Live Truth (Baseline `2026-11-28 16:50 CT`, Reconciled `2026-12-06 22:36 CT`)

- `https://demo.refugesite.com` is at **Grade B** (`PR #84` / `67ce03a`, Closes `#46`, squash-merged and live). Visitors can write a post in `Show & Tell`, reload without losing it (`DemoLocalStore`), and open post/gathering detail screens with crisp Material Icons (`#74`), verified via live Maestro screenshots.
- Self-hosted PowerSync OE round-trip proof (`#35`, Closes `#34`) is merged and healthy beside Postgres (`1 GB` WAL cap).
- `https://salesdemo.refugesite.com` is live with its Caddy vhost committed (`PR #75`, `#36`).
- On `main` since Nov 28 (`#50`–`#59`, `#73`, `#89`, `#92`, `#102`, `#103`, `#105`, `#106`, `#107`, `#108`, `#110`, `#116`): Android Gradle/`:app`, Patrol `4.10.0` smoke & journeys, Firebase Test Lab runner + `aapt2` check, manual `.github/workflows/ftl.yml`, backup tooling, `refuge_ui 0.1.0`, Forgejo 15 private Pub registry (`Closes #15`, awaiting live VPS publish), shared club backend (`Part of #82`, `Part of #83`; `#90`/`#93` closed superseded), `#47` Workshop Notes, `#48` DM persistence, and split `just` gates.

## Strict Execution Order (Historical Nov 28 Sequence, Reconciled Dec 6)

Start each item only after the previous gate passes. Do not rip out TLS, the neutral shell, PowerSync, or CI tests. Do not lower the `.coverage_baseline` (`85.00%`).

1. **Docs Hub PR (`Part of #38, Closes #40`):** Squash-merge the cross-linked PM status/grade/package docs PR once CI is green and available review findings are addressed. About 10 files per pull request is a rule of thumb. Readable, reviewable pull requests are the goal. A cohesive larger pull request is allowed when its description states the reason.
2. **Issue `#47`:** Merged as `#107` (`2026-12-03`). Workshop Notes and three seeded members are on `main`. The live host has not been redeployed, so this is not a live grade change.
3. **Issue `#48`:** Merged as `#108` (`2026-12-04`). A direct message that survives reload is on `main`. Grade B+ still needs a demo redeploy and desktop (`1280x900`) plus mobile (`390x844`) checks. This docs change does not deploy. Keep default `/` free of courses, billing, video, or logos.
4. **Post-B+ Stretch (ONLY after `#47` + `#48` are live on `demo.refugesite.com` and Maestro-passed):**
   - **Neutral Golf-Club Community Showcase (`Fairway Oaks Golf Club`):** Accessible via workspace switcher / `?demo=golf` with 3 neutral spaces, 3 member personas, and zero private-app source copied (alongside the shared Postgres club backend track: `#103` landed the `x-club-guest`-isolated backend; `#82`/`#87`/`#83` client/CORS/chip slices remain open).
   - **Course, Mux & GetStream Modules:** Env-driven adapters with interactive UI stubs and shell verifiers (`verify_mux_module.sh`, `verify_stream_module.sh`) since `MUX_*` and `DEMO_STREAM_API_KEY` are unset on the VPS (zero paid accounts, zero keys printed or committed).
5. **Grade A- & Portfolio Follow-Ups:**
   - `#60` (`$49/mo` proposed copy & `Coming soon` snackbar aligned between `salesdemo` & `demo`), `#85` (`/status` DB-field trim), `#86` (15-minute uptime workflow), R2 provisioning and live backup proof following merged `#73`, live VPS `pub.refugesite.com` append/publish following merged `#106` (`Closes #15`), and `#61`–`#81` (multi-tenant spaces contract + BEMA forge tenant `#70`).

## Guardrails

- **Public MIT repo safety:** Zero secrets, `.env` dumps, personal emails, home paths, raw origin IPs, or private client/church identifiers in committed files or public issues.
- **GitHub MCP first:** Never run `git push`/`pull`/`fetch` or open web forms. About 10 files per pull request is a rule of thumb. Readable, reviewable pull requests are the goal. A cohesive larger pull request is allowed when its description states the reason. Squash-merge only this repo after green CI and addressed review findings.
- **No infrastructure mutation:** No DNS edits, no reboots, no firewall/SSH changes, no container teardowns, no logos without written permission.
