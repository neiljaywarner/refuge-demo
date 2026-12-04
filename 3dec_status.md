# 3 Dec Self-Hosted PowerSync + Forgejo Private Pub Demo — Status Hub (`3dec_status.md`)

> **Updated:** `2026-12-03 23:45 CT` (`America/Chicago`) · **Tracking Issue:** [`neiljaywarner/refuge-demo#101`](https://github.com/neiljaywarner/refuge-demo/issues/101) (resolves `#15` -> bootstraps `neiljaywarner/refuge-powersync-demo` `M1`–`M5`)
> **Decision Trail:** [`decisions.tsv`](./decisions.tsv) (not in this PR; file cap)

---

## 0. LIVE WIP TL;DR (Current In-Flight Tasks — Never Wonder)

Demo grades are unchanged by the gates slice. `demo.refugesite.com` is **B**. `pub.refugesite.com` is **M0b CI**. `refuge-powersync-demo` is **Pre-M1**.

### Now

| Field | Value |
| :--- | :--- |
| **Grade** | `demo.refugesite.com` **B** (`#47`/`#48` still needed for **B+**). `pub.refugesite.com` **M0b CI**. `refuge-powersync-demo` **Pre-M1**. |
| **Last updated** | `2026-12-03 23:45` America/Chicago |
| **WIP** | `chore/auxano-first-wave`: `just format`, `just analyze`, `just test`, `just status`, plus `.cursor/rules/demo-gates.mdc`. |
| **Waiting on** | CI for this gates PR. `PR #106` (`feat/15b-forgejo-pub-registry`) stays on its own branch; do not push it from here. |
| **ETA** | ~15m for this PR's CI |
| **Start** | `2026-12-03 23:41 CT` |
| **End** | open |

### Next 3 mini-milestones

1. Land the gates PR if CI is green and the diff is only the justfile, the rule, and this status file.
2. Leave `PR #106` (M0b) on its own branch until that PR's CI is green. Do not push `feat/15b-forgejo-pub-registry` or `PR #96`.
3. Second-wave issue lists the remaining generic Auxano practices. Do not implement them in this PR.

---

## 1. TL;DR & Executive Status

### Demo Grades & Percent Complete (`2026-12-03 20:52 CT`)

| Demo / Track | Current Grade | Target Grade | % Complete | What's Left |
| :--- | :---: | :---: | :---: | :--- |
| **`demo.refugesite.com`** | **B** | **B+ -> A-** | **70%** | `#47` (2nd space + 3 people) & `#48` (DM surviving reload) for **B+**; Maestro proof |
| **`pub.refugesite.com` (`#15`)** | **M0a Done / M0b WIP** | **A** | **75%** | `PR #106` CI green -> squash-merge -> live VPS Caddy append & publish |
| **`neiljaywarner/refuge-powersync-demo`** | **Pre-M1** | **A** | **0%** | `M1` (repo/docs/CI) -> `M2` (PowerSync OE + Dart gateway) -> `M3`–`M5` |
| **`salesdemo.refugesite.com`** | **B-** | **B+** | **65%** | `#60` `$49/mo` / `Coming soon` alignment + PR `#6` review threads |
| **`golfclub` / `runclub` (`#90`, `#93`)** | **WIP (PRs Open)** | **B+** | **60%** | Owner confirmation gate on `#90` (42 files) + `#93` (34 files) |

- **Locked Architecture (Option 2):** 100% self-hosted on `refuge-vps` (IPv4-only) + Public MIT repo `neiljaywarner/refuge-powersync-demo`. Zero Supabase, zero MongoDB (`storage: type: postgresql` in PowerSync OE).
- **VPS Safety:** `pub.refugesite.com` DNS already resolves to `refuge-vps`. Live `/opt/refuge-demo/infra/Caddyfile` and `sync-config.yaml` have active staging routes on `demo.refugesite.com` — **never overwrite**; always back up and append only `pub.refugesite.com`, and isolate `refuge_ps_live` behind `bemademo.refugesite.com`.
- **Current Progress:** `M0a` merged as `PR #102` (`730231c`). `M0b` is `PR #106` on its own branch. Tonight's gates slice does not push that branch.

---

## 2. Mini-Milestones Log

| ID | Mini-Milestone | Start (CT) | End (CT) | State | ETA (if WIP) | Waiting On (Condition to End) | Evidence |
| :--- | :--- | :---: | :---: | :---: | :---: | :--- | :--- |
| **M0.0** | Live Topology Audit, Dart-First/Show-Your-Work Rules, PR Audit & `decisions.tsv` Init | `2026-12-02 20:13` | `2026-12-02 20:36` | `DONE` | — | None | VPS IPv4/DNS check; `decisions.tsv` |
| **Handoff** | Open PR Triage, Dec 3 Blueprint, Public GitHub Issue `#101` | `2026-12-03 00:40` | `2026-12-03 00:57` | `DONE` | — | None | `neiljaywarner/refuge-demo#101` |
| **M0a** | `packages/refuge_ui 0.1.0` (`Part of #15`, 9 files) | `2026-12-02 20:36` | `2026-12-03 20:37` | `DONE` | — | None | `PR #102` merged (`730231c`), CI `47252484297` green |
| **M0b** | Forgejo 15 LTS Compose + Caddy + `tool/forgejo_pub_cli.dart` + Live `pub.refugesite.com` (`Closes #15`) | `2026-12-03 20:37` | — | `WIP` | `~20m` | `PR #106` CI green -> squash-merge -> live VPS append & publish | `PR #106` (`2df37b5`) |
| **M1a** | Create Public MIT `neiljaywarner/refuge-powersync-demo` + Issues `#1`–`#5` + Forgejo `hosted:` Skeleton | — | — | `PENDING` | `~15m` | `M0b` live packages published | — |
| **M1b** | Docs (`GLOSSARY.md`, `docs/adr/0001`–`0005`, `docs/wiki/`, `AGENTS.md`, `status.md`) + `tool/ci_guard.dart` | — | — | `PENDING` | `~15m` | CI privacy guard & analyzer clean (`<= 10` files) | — |
| **M2a** | Postgres 16 + PowerSync OE (No MongoDB) + Pure-Dart Auth/CRUD Server + `tool/verify_powersync.dart` (`#2`) | — | — | `PENDING` | `~25m` | Docker PowerSync roundtrip green in CI (`-p refuge_ps_ci_*`) | — |
| **M2b** | Live Isolated `refuge_ps_live` Deploy on `bemademo.refugesite.com` (`refuge-vps`) | — | — | `PENDING` | `~10m` | `demo.refugesite.com` `HTTP 200` + `/sync/stream` untouched; new stack healthy | — |
| **M3** | Real `package:powersync` + `sqlite_async` + Web WASM Workers + `#977` Deterministic IDs (`#3`) | — | — | `PENDING` | `~30m` | SQLite tests green, `dart analyze` clean, PR merged | — |
| **M4** | Sanctuary UI (`HookConsumerWidget`) + `bdd_widget_test` + `patrol_finders` (`#4`) | — | — | `PENDING` | `~25m` | Coverage `>= 85%`, `flutter build web --release --no-wasm-dry-run` green | — |
| **M5** | Live Marionette + Maestro E2E (`emulator-5558` + Chrome), Isolated Web Preview & Trail Audit (`#5`) | — | — | `PENDING` | `~25m` | Before/After screenshots verified, `decisions.tsv` audited | — |

---

## 3. Next 7 Planned Mini-Milestones

| # | Mini-Milestone | Repo / Issue | Est. Duration | Scope & Exit Criteria |
| :-: | :--- | :--- | :---: | :--- |
| **1** | **Land M0a (`PR #102`)** | `refuge-demo` (`Part of #15`) | `~5m` | Confirm CI + CodeRabbit on `PR #102`, squash-merge. |
| **2** | **M0b — Forgejo 15 `pub.refugesite.com`** | `refuge-demo` (`Closes #15`) | `~25m` | `forgejo:15` compose + Caddy vhost + `tool/forgejo_pub_cli.dart` + CI proof + safe live VPS Caddy append + publish `refuge_core` & `refuge_ui`. |
| **3** | **M1a — Bootstrap `refuge-powersync-demo`** | `refuge-powersync-demo` (`#1`) | `~15m` | Public MIT repo, `hosted:` Forgejo deps, minimal `lib/main.dart`, `.coderabbit.yaml`, CI. |
| **4** | **M1b — Docs & `tool/ci_guard.dart`** | `refuge-powersync-demo` (`#1`) | `~15m` | `GLOSSARY.md`, `docs/adr/0001`–`0005`, `docs/wiki/`, `status.md`, `tool/ci_guard.dart`. |
| **5** | **M2a + M2b — Self-Hosted PowerSync + Dart Gateway** | `refuge-powersync-demo` (`#2`) | `~35m` | Postgres 16 + PowerSync OE (`storage: type: postgresql`) + `server/bin/server.dart` + `tool/verify_powersync.dart` + `bemademo.refugesite.com` deploy. |
| **6** | **M3 — Real `package:powersync` + WASM** | `refuge-powersync-demo` (`#3`) | `~30m` | `sqlite3.wasm`, `PowerSyncDatabase`, `RefugePowerSyncConnector`, `#977` deterministic IDs, SQLite tests. |
| **7** | **M4 + M5 — Sanctuary UI, Patrol/BDD & Live E2E** | `refuge-powersync-demo` (`#4`, `#5`) | `~50m` | `HookConsumerWidget` UI, `>= 85%` coverage, Marionette + Maestro Before/After PNGs, Web preview deploy, `decisions.tsv` audit. |

---

## 4. Next 3 mini-milestones

1. Land the gates PR (`just format` / `just analyze` / `just test` / `just status` + one rule) if CI is green and the diff stays on those files.
2. Leave M0b `PR #106` on `feat/15b-forgejo-pub-registry` until that PR's own CI is green. No push from this slice.
3. Second-wave issue: leftover generic practices (hooks, doctor, SDK pin, line length, agent symlinks). Not this PR.

### Track plan (kept)

| Order | Milestone | Issues | Goal & Verification Gate |
| :---: | :--- | :--- | :--- |
| **1** | **M0 — `refuge_ui` + Forgejo 15 Private Pub Registry** | `refuge-demo#15` | `PR #102` merged; `https://pub.refugesite.com` live with TLS serving `refuge_core` & `refuge_ui`; `verify_forgejo_pub.sh` green in CI. |
| **2** | **M1–M4 — Public MIT Real PowerSync Sanctuary App** | `refuge-powersync-demo#1`–`#4` | Consumes Forgejo packages over `hosted:`, syncs real offline SQLite/WASM writes through Postgres-backed PowerSync OE + pure-Dart CRUD gateway, `>= 85%` coverage. |
| **3** | **M5 — Live Device/Chrome Proof, Preview & Audit** | `refuge-powersync-demo#5` | Verified offline->queue->reconnect->2nd-client sync on Chrome & Android emulator via Marionette & Maestro, Web preview deployed, `decisions.tsv` audited. |

---

## 5. FAQ

1. **Why Zero Supabase & Zero MongoDB?** `refuge-vps` is IPv4-only (Supabase Free direct Postgres is IPv6-only), and PowerSync OE unified mode (`storage: type: postgresql`) eliminates MongoDB replica sets and ~400 MB+ RAM.
2. **Why split M0a/M0b and M1a/M1b?** Every new PR is capped at `<= 10` files for fast CI and focused CodeRabbit reviews.

---

## 6. Troubleshooting

- **`dart pub publish` fails on workspace member:** Stage in temp dir, strip `resolution: workspace`, rewrite internal path deps to `hosted:`, clean up in `try/finally` (`tool/forgejo_pub_cli.dart`).
- **`verify_caddy_routing.sh` fails:** Validate Caddyfile syntax with `caddy validate` and run `verify_caddy_routing.sh` before pushing M0b.

---

## Appendix V — Live UI & Network Verifications (Marionette MCP & Maestro)

| Target | Tool | Scenario | Baseline | Status |
| :--- | :--- | :--- | :--- | :---: |
| `demo.refugesite.com` | `curl -fsSI` | Non-regression after VPS Caddy update | `HTTP 200` (`2026-12-02`) | `PASS (Baseline)` |
| `pub.refugesite.com` | `curl` / `dart pub get` | TLS + private Pub metadata & tarball pull | DNS -> VPS | `PENDING (M0b)` |
| Chrome & Android Emulator | Marionette MCP + Maestro | Offline write -> `ps_crud` -> reconnect -> 2nd client sync | — | `PENDING (M5)` |

---

## Appendix T — Automated Tests (Patrol, `bdd_widget_test`, Unit & SQLite)

| Suite / Runner | Scope | Command | Current Result |
| :--- | :--- | :--- | :---: |
| `refuge_ui` Static Analysis & Tests | `SensoryMode`, `SensoryThemeData`, `LiveSyncStatusChip`, `SanctuarySpaceHeader`, `EmptyStateCard` | `dart analyze --fatal-infos` + `flutter test packages/refuge_ui/test` | **`4/4 PASS` (Local M0a)** |
| Forgejo 15 Docker E2E Proof | Ephemeral Forgejo 15 publish + idempotency + `401`/`200` checks | `bash infra/scripts/verify_forgejo_pub.sh` | `PENDING (M0b)` |
| CI Privacy & Secret Firewall | `tool/ci_guard.dart` | `dart run tool/ci_guard.dart` | `PENDING (M1)` |
| PowerSync Postgres Roundtrip | `tool/verify_powersync.dart` | `dart run tool/verify_powersync.dart` | `PENDING (M2)` |
| Real `PowerSyncDatabase` SQLite Tests | `ps_crud` + `#977` | `flutter test test/powersync_repository_test.dart` | `PENDING (M3)` |
