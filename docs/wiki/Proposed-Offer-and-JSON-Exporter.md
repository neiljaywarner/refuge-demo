# Proposed Offer & JSON Exporter (`ProposedOffer` -> `proposed_offer.json`)

> **Dart Source:** [`packages/refuge_core/lib/src/proposed_offer.dart`](../../packages/refuge_core/lib/src/proposed_offer.dart) · **Exporter:** [`packages/refuge_core/tool/export_proposed_offer.dart`](../../packages/refuge_core/tool/export_proposed_offer.dart) · **Generated JSON:** [`packages/refuge_core/generated/proposed_offer.json`](../../packages/refuge_core/generated/proposed_offer.json)  
> **Cross-Repo Companion:** [`Theme Tokens` (`refuge-powersync-demo`)](https://github.com/neiljaywarner/refuge-powersync-demo/blob/main/docs/wiki/Theme-Tokens.md)

The JSON exporter turns one checked-in Dart constants file into a static JSON price sheet so Flutter apps and HTML/Node marketing sites never tell two different stories.

---

## 1. Non-Technical Guide (Business, Sales, Product & Design)

### Business & Sales Perspective ("One Price Sheet, Zero Drift")
- **Single source of truth for pricing & promises:** Every public demo number (`$49/mo`), the proposed-status wording (`$49/mo (proposed) for a community or group.`), the honest disclaimer (*"Nothing is for sale yet, and pricing may change."*), `Coming soon` status, and what is **Now** (`Spaces`, `Feed`) vs **Soon** (`Direct messages`, `Events`) lives in **one** place.
- **No accidental contradiction on a sales call:** Because the Flutter demo app and the static HTML marketing demo (`salesdemo.refugesite.com`, planned consumer) read from the same exported values, a prospect can click back and forth between the pitch site and the interactive app without ever seeing `$49/mo` in one place and stale test copy in another.
- **Legal & honesty safeguard:** Keeping `isProposed: true` and the exact non-sale disclaimer in shared code prevents premature "checkout" expectations before pilot contracts open.

### Product & Visual Design / Art Perspective ("Consistent Microcopy Across Surfaces")
- **Unified labels across HTML and Flutter:** Button text (`Start a pilot (Coming soon)`), snackbar confirmation (*"Contact is coming soon. Thanks for your interest!"*), and card hierarchy use identical strings across CSS/HTML landing pages and Material/Flutter cards.
- **Designers edit once, not twice:** If product or design changes CTA copy or shifts a feature from **Soon** to **Now**, updating one Dart class and regenerating the JSON updates both apps cleanly without manual copy-paste across repositories.

---

## 2. Technical Architecture

```mermaid
flowchart LR
    Src["packages/refuge_core/lib/src/proposed_offer.dart<br/>ProposedOffer constants + toJson()"] -->|Direct Dart import| Demo["apps/demo/lib/src/demo_shell.dart<br/>_ProposedOfferCard + DemoKeys.pilotCta"]
    Src -->|Run exporter CLI| Exporter["packages/refuge_core/tool/export_proposed_offer.dart"]
    Exporter -->|Generates deterministic JSON| Json["packages/refuge_core/generated/proposed_offer.json"]
    Json -->|Planned HTML/Node consumer| Sales["refuge-salesdemo build script<br/>(no Dart SDK needed)"]
```

### Why the Exporter Lives Under `packages/refuge_core/tool/`
- Root `pubspec.yaml` configures a Dart workspace without declaring a direct root dependency on `refuge_core`. Placing the script in `packages/refuge_core/tool/export_proposed_offer.dart` lets it import `package:refuge_core/refuge_core.dart` cleanly under `refuge_core`'s own `pubspec.yaml` with zero `depend_on_referenced_packages` lint warnings.
- Downstream HTML/Node repos (`refuge-salesdemo`) only need plain JSON (`packages/refuge_core/generated/proposed_offer.json`)—zero Flutter or Dart toolchain install required in a Node build pipeline.

### Regenerating & Verifying Drift

```bash
# Regenerate JSON after editing ProposedOffer constants
dart run packages/refuge_core/tool/export_proposed_offer.dart

# Verify generated JSON matches Dart constants (exits 1 on drift)
dart run packages/refuge_core/tool/export_proposed_offer.dart --check
```

Unit tests in [`packages/refuge_core/test/refuge_core_test.dart`](../../packages/refuge_core/test/refuge_core_test.dart) lock every constant and JSON key, while Patrol widget tests in [`apps/demo/test/demo_shell_test.dart`](../../apps/demo/test/demo_shell_test.dart) verify narrow mobile (`360x800`) layout and CTA `SnackBar` behavior.
