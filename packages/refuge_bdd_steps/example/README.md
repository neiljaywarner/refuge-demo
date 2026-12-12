# refuge_bdd_steps example

This package's runnable example is its own test suite:

- `test/features/shared_steps.feature` — Scenario Outline for multiple tenants
- `build.yaml` — `include: package:refuge_bdd_steps/bdd_options.yaml`

```bash
dart run build_runner build
flutter test
```