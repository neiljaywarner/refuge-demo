import 'package:test/test.dart';

/// Isolated pending specs for journeys that are not implemented on `main`.
///
/// These stay skipped so CI stays green. Each skip names the tracking issue.
void main() {
  test(
    'Pending: BEMA tenant shell on the forge',
    () {},
    skip: 'Pending: #70 Bema demo on the forge',
  );
  test(
    'Pending: tenant preset switcher in apps/demo',
    () {},
    skip: 'Pending: #160 instant vertical preset switcher',
  );
  test('Pending: group video walkthrough', () {}, skip: 'Pending: #30 group video walkthrough');
  test(
    'Pending: weekly rhythm hero cards',
    () {},
    skip: 'Pending: #166 rhythm Gherkin and widget tests',
  );
  test(
    'Pending: Pixel 9a Android Maestro smoke',
    () {},
    skip: 'Pending: #26 Android Maestro flow after a device run',
  );
  test(
    'Pending: hosted refuge_bdd_steps consumers',
    () {},
    skip: 'Pending: #148 after draft #149 shared steps merge',
  );
}
