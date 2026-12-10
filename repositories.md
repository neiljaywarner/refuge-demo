# Refuge Ecosystem Repository Map (`repositories.md`)

> **Platform Hub & Consolidation RFC:** [`neiljaywarner/refuge-demo#122`](https://github.com/neiljaywarner/refuge-demo/issues/122)

> [!CAUTION]
> **Production App Guardrail (`neiljaywarner/refuge`):** `neiljaywarner/refuge` is the **separate Belong production repository**. Demo sandboxes (`refuge-demo`, `refuge-powersync-demo`, `refuge-salesdemo`, `refuge-club-demos`) must never write production configs, secrets, or deploy targets.

---

## 1. Repository Matrix (Why Each Repository Exists)

| Repository | Visibility | Role & Live URL(s) | Consolidation / Archive Issue |
| :--- | :---: | :--- | :--- |
| **[`neiljaywarner/refuge`](https://github.com/neiljaywarner/refuge)** | Public | **Belong Production App** — strictly separate from demo configs and sandboxes | Protected (explicit backports only) |
| **[`neiljaywarner/refuge-demo`](https://github.com/neiljaywarner/refuge-demo)** | Public MIT | **`[HUB]` Refuge Platform Hub:** shared packages (`refuge_core`, `refuge_ui`), Forgejo 15 `pub.refugesite.com`, Serverpod 4 + Postgres 16 VPS demos (`demo.refugesite.com`, `bemademo.refugesite.com`) | Candidate canonical `refugesite` monorepo — [`#122`](https://github.com/neiljaywarner/refuge-demo/issues/122) |
| **[`neiljaywarner/refuge-powersync-demo`](https://github.com/neiljaywarner/refuge-powersync-demo)** | Public MIT | **`[SPIKE]` Offline-First PowerSync + Serverpod Lab** ("Sanctuary" MIT demo): Postgres 16 + PowerSync OE (`storage: type: postgresql`), zero Supabase/MongoDB | Fold back & archive criteria: [`#63`](https://github.com/neiljaywarner/refuge-powersync-demo/issues/63) |
| **[`neiljaywarner/refuge-salesdemo`](https://github.com/neiljaywarner/refuge-salesdemo)** | Public HTML/Node | **`[SITE]` Static Marketing Demo** (`salesdemo.refugesite.com`, proposed `$49/mo`, `noindex`, Contact/Waitlist `Coming soon`) | Standalone vs monorepo decision: [`#9`](https://github.com/neiljaywarner/refuge-salesdemo/issues/9) |
| **[`neiljaywarner/refuge-club-demos`](https://github.com/neiljaywarner/refuge-club-demos)** | Public MIT | **`[VERTICALS]` Club UI Verticals:** `golfclub/` (`refuge-golfclub-demo.web.app`) & `runclub/` (`refuge-runclub-demo.web.app`) | Wire `#82`/`#83`/`#87`, then fold/archive: [`#5`](https://github.com/neiljaywarner/refuge-club-demos/issues/5) |
| **[`neiljaywarner/auxano-guild-refuge-demo`](https://github.com/neiljaywarner/auxano-guild-refuge-demo)** | Private | **`[PARTNER THIN WRAPPER]`** Auxano Guild (`auxanocoursedemo`) consuming Forgejo packages + `#80` optional metadata + future `refuge_mux` | Stays separate private thin wrapper: [`#26`](https://github.com/neiljaywarner/auxano-guild-refuge-demo/issues/26) |
| **[`neiljaywarner/bema-group`](https://github.com/neiljaywarner/bema-group)** | Private | **`[LEGACY / ARCHIVE CANDIDATE]`** Early private BEMA fork superseded by `apps/bemademo` and `refuge-powersync-demo#46` | Archive after `bemademo` verify: [`#1`](https://github.com/neiljaywarner/bema-group/issues/1) |
| **[`neiljaywarner/refuge4serverpod`](https://github.com/neiljaywarner/refuge4serverpod)** | Public | **`[LEGACY / ARCHIVE CANDIDATE]`** Early Serverpod prototype superseded by `refuge` and `refuge-demo` | Issue audit & archive readiness: [`#32`](https://github.com/neiljaywarner/refuge4serverpod/issues/32) |
| **[`neiljaywarner/gtd-infrastructure`](https://github.com/neiljaywarner/gtd-infrastructure)** | Private | Shared `just` + Dart QA checklists & agent tooling (`beads` `#27`, Vysor `#28`) | Independent tooling repo |
| **`archived-poc-supabase-powersync`** | Private Archived | Archived early Supabase POC (zero Supabase rule forbids revival) | Archived |

---

## 2. Plain-English Summary: Why Multiple Repositories Exist

1. **`refuge` = Production Belong.** Production code and live members stay isolated from architecture experiments and white-label demo sandboxes.
2. **`refuge-demo` = Shared Platform Hub (`demo.refugesite.com`, `bemademo.refugesite.com`).** Owns `packages/refuge_core`, `packages/refuge_ui`, Forgejo 15 `pub.refugesite.com`, multi-tenant isolation (`#112`), and shared contracts (`#60`, `#80`, `#82`, `#87`).
3. **`refuge-powersync-demo` = Isolated Sync Engine Lab.** Develops PowerSync OE + Postgres 16 WAL + Serverpod migration (`#33`) in tight PR slices before converging back via [`refuge-demo#122`](https://github.com/neiljaywarner/refuge-demo/issues/122).
4. **`refuge-salesdemo` & `refuge-club-demos` = Vertical Demo Frontends.** Static marketing (`salesdemo`) consumes exported constants from `ProposedOffer` (`#60`); club verticals (`golfclub`, `runclub`) wire into shared `/api/v1/clubs/*` endpoints (`#82`, `#83`, `#87`).
5. **`auxano-guild-refuge-demo` = Separate Private Partner Wrapper.** Consumes published MIT Forgejo packages (`pub.refugesite.com`) without exposing private client copy or course media IDs in public repos.
