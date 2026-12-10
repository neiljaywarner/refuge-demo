# Refuge Ecosystem Repository Map (`repositories.md`)

> **Platform Hub & Consolidation RFC:** [`neiljaywarner/refuge-demo#122`](https://github.com/neiljaywarner/refuge-demo/issues/122)

> [!CAUTION]
> **Production App Guardrail (`neiljaywarner/refuge`):** `neiljaywarner/refuge` is the **separate production community repository**. Demo sandboxes (`refuge-demo`, `refuge-powersync-demo`, `refuge-salesdemo`, `refuge-club-demos`) must never write production configs, secrets, or deploy targets.

---

## 1. Repository Matrix (Why Each Repository Exists)

| Repository | Visibility | Role & Live URL(s) | Consolidation / Archive Status |
| :--- | :---: | :--- | :--- |
| **[`neiljaywarner/refuge`](https://github.com/neiljaywarner/refuge)** | Public | **Production Community App** — strictly separate from demo configs and sandboxes | Protected (explicit backports only) |
| **[`neiljaywarner/refuge-demo`](https://github.com/neiljaywarner/refuge-demo)** | Public MIT | **`[HUB]` Refuge Platform Hub:** shared packages (`refuge_core`, `refuge_ui`), planned Forgejo 15 `pub.refugesite.com` registry, Serverpod 4 + Postgres 16 VPS demos (`demo.refugesite.com`, `bemademo.refugesite.com`) | Candidate canonical `refugesite` monorepo — [`#122`](https://github.com/neiljaywarner/refuge-demo/issues/122) |
| **[`neiljaywarner/refuge-powersync-demo`](https://github.com/neiljaywarner/refuge-powersync-demo)** | Public MIT | **`[SPIKE]` Offline-First PowerSync + Serverpod Lab** ("Sanctuary" MIT demo): Postgres 16 + PowerSync OE (`storage: type: postgresql`), zero Supabase/MongoDB | Fold back & archive criteria: [`#63`](https://github.com/neiljaywarner/refuge-powersync-demo/issues/63) |
| **[`neiljaywarner/refuge-salesdemo`](https://github.com/neiljaywarner/refuge-salesdemo)** | Public HTML/Node | **`[SITE]` Static Marketing Demo** (`salesdemo.refugesite.com`, proposed `$49/mo`, `noindex`, Contact/Waitlist `Coming soon`) | Standalone vs monorepo decision: [`#9`](https://github.com/neiljaywarner/refuge-salesdemo/issues/9) |
| **[`neiljaywarner/refuge-club-demos`](https://github.com/neiljaywarner/refuge-club-demos)** | Public MIT | **`[VERTICALS]` Club UI Verticals:** `golfclub/` (`refuge-golfclub-demo.web.app`) & `runclub/` (`refuge-runclub-demo.web.app`) | Planned wiring to `#82`/`#83`/`#87`, then fold/archive: [`#5`](https://github.com/neiljaywarner/refuge-club-demos/issues/5) |
| **[`neiljaywarner/refuge4serverpod`](https://github.com/neiljaywarner/refuge4serverpod)** | Public | **`[LEGACY / ARCHIVE CANDIDATE]`** Early Serverpod prototype superseded by `refuge` and `refuge-demo` | Issue audit & archive readiness: [`#32`](https://github.com/neiljaywarner/refuge4serverpod/issues/32) |
| **Private Partner Wrapper** | Private | **`[PARTNER THIN WRAPPER]`** Keeps partner copy and course media outside public repos; planned consumer of MIT Forgejo packages (`pub.refugesite.com`) once published | Kept strictly out of public repos |
| **Private Tooling & Legacy Sandboxes** | Private | Shared agent QA checklists (`just` / Dart guards) & superseded early private sandboxes / archived Supabase POC | Tracked outside public demo repos |

---

## 2. Plain-English Summary: Why Multiple Repositories Exist

1. **`refuge` = Production App.** Production code and live members stay isolated from architecture experiments and white-label demo sandboxes.
2. **`refuge-demo` = Shared Platform Hub (`demo.refugesite.com`, `bemademo.refugesite.com`).** Owns `packages/refuge_core`, `packages/refuge_ui`, planned Forgejo 15 `pub.refugesite.com` publishing, multi-tenant isolation (`#112`), and shared contracts (`#60`, `#80`, `#82`, `#87`).
3. **`refuge-powersync-demo` = Isolated Sync Engine Lab.** Develops PowerSync OE + Postgres 16 WAL + Serverpod migration (`#33`) in tight PR slices before converging back via [`refuge-demo#122`](https://github.com/neiljaywarner/refuge-demo/issues/122).
4. **`refuge-salesdemo` & `refuge-club-demos` = Vertical Demo Frontends.** Static marketing (`salesdemo`) is **planned** to consume exported constants from `ProposedOffer` (`#60`); club verticals (`golfclub`, `runclub`) are **planned** to wire into shared `/api/v1/clubs/*` endpoints (`#82`, `#83`, `#87`).
5. **Private Partner Thin Wrapper (Out-of-Repo).** Keeps partner-specific copy and media private while **planning** to consume published MIT packages from `pub.refugesite.com` once initial Forgejo publication and package integration land.
