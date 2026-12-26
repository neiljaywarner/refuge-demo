# refuge_bdd_steps

Reusable [`bdd_widget_test`](https://pub.dev/packages/bdd_widget_test) step definitions for Refuge tenant apps. Steps locate widgets by **`Semantics.identifier`**, using the shared contract in [`refuge_testing`](../refuge_testing) (`RefugeSemantics`).

## Consumer setup

1. Add dependencies:

```yaml
dependencies:
  refuge_bdd_steps:
    hosted: https://pub.refugesite.com/api/packages/refuge/pub
    version: ^0.1.0
  refuge_testing:
    hosted: https://pub.refugesite.com/api/packages/refuge/pub
    version: ^0.1.0
  patrol: ^4.10.0

dev_dependencies:
  bdd_widget_test: ^3.1.0
  build_runner: ^2.4.15
  integration_test:
    sdk: flutter
```

## Fast widget BDD (`test/`)

1. Point code generation at the **widget** step catalog (`lib/bdd_options.yaml`):

```yaml
targets:
  $default:
    sources:
      - test/**
      - lib/**
      - $package$
    builders:
      bdd_widget_test|featureBuilder:
        generate_for:
          - test/**.feature
        options:
          include: package:refuge_bdd_steps/bdd_options.yaml
          customHeaders:
            - "import 'package:flutter/material.dart';"
            - "import 'package:flutter_test/flutter_test.dart';"
```

2. Write `.feature` files under `test/`, run `dart run build_runner build`, then:

```bash
flutter test --coverage
```

## Watchable Patrol BDD (`integration_test/`)

Patrol 3+ steps live under `lib/patrol_step/` and delegate to the widget steps via `$.tester` (no duplicated semantics logic). Configure generation with `lib/bdd_patrol_options.yaml` (`patrolTest`, `PatrolIntegrationTester`, `$`, `includeIntegrationTestBinding: false`).

```yaml
targets:
  $default:
    sources:
      - test/**
      - integration_test/**
      - lib/**
      - $package$
    builders:
      bdd_widget_test|featureBuilder:
        generate_for:
          - test/**.feature
        options:
          include: package:refuge_bdd_steps/bdd_options.yaml
          customHeaders:
            - "import 'package:flutter/material.dart';"
            - "import 'package:flutter_test/flutter_test.dart';"
  integration_bdd:
    sources:
      - integration_test/**
      - lib/**
      - $package$
    builders:
      bdd_widget_test|featureBuilder:
        generate_for:
          - integration_test/**.feature
        options:
          include: package:refuge_bdd_steps/bdd_patrol_options.yaml
```

For a single Patrol feature file, keep the `include: package:refuge_bdd_steps/bdd_patrol_options.yaml` builder option (which supplies Patrol headers and `externalSteps`); feature tags only override the test method and tester identifiers.

For native taps outside Flutter, add per-scenario `@scenarioParams:nativeAutomation:true` on its own line.

3. Generate and run on a Mac or device:

```bash
dart run build_runner build
patrol test --coverage
# or: patrol develop
```

This package includes `integration_test/features/patrol_shared_steps.feature` as a minimal analyzed example (see generated `patrol_shared_steps_test.dart`).

### How external steps resolve

`bdd_widget_test` 1.8.x+ matches Gherkin steps to **top-level functions** in the files listed under `externalSteps` (or an included `bdd_options.yaml`). It does not copy step sources into `test/step/`; it imports the package paths directly when generating `*_test.dart` files. New scenarios only need new `.feature` text when an existing step phrase already maps to a shared function.

## Step catalog (semantics-id first)

| Step | Notes |
| --- | --- |
| `Given the app is running as tenant {slug}` | Pumps the neutral fixture; tenant apps replace this with their shell in production tests. |
| `Given I am signed in as the demo member` | Toggles the signed-in fixture precondition. |
| `Given sensory mode is {mode}` | String slug (`sage`, `clean`, `charcoal`, `contrast`). |
| `Given font scale is {scale}` | `double` text scale. |
| `Given the device is offline` / `online` | Offline banner in the fixture. |
| `When I tap {id}` / `I enter {text} into {id}` | Uses `find.bySemanticsIdentifier`. |
| `When I scroll until I see {id}` | Scrolls the first `Scrollable`. |
| `When I open the {tab} tab` | `home`, `notifications`, `messages`, or `search`. |
| `When I go back` | `Navigator.pop`. |
| `Then I see {id}` / `I don't see {id}` | Contract id visibility. |
| `Then I see {n} items in {id}` | Counts `ListTile` descendants. |
| `Then {id} shows a spinner` | `CircularProgressIndicator` under the id subtree. |
| `Then {id} is disabled while busy` | Semantics enabled flag. |
| `Then I see semantics label {label} on {id}` | Accessibility label assert. |

Missing ids throw `TestFailure` messages that include `RefugeSemantics.missingContractHint` and the closest on-screen contract ids.

## Example

See `test/features/shared_steps.feature` in this package (Scenario Outline for `belong` and `bema` tenants).