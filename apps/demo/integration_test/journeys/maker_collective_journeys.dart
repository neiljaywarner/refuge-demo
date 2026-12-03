import 'package:demo/src/demo_shell.dart';
import 'package:patrol/patrol.dart';

import '../robots/demo_shell_robot.dart';

/// Registers the three maker-collective journeys.
///
/// `integration_test/home_smoke_test.dart` calls this so the existing Test Lab
/// target runs every journey. `main` lets `patrol test -t` this file directly.
void registerMakerCollectiveJourneys() {
  patrolTest(
    'Scenario: Visitor reads the featured Show & Tell post',
    tags: const ['journey', 'home'],
    ($) async {
      await $.pumpWidgetAndSettle(const DemoApp());
      await DemoShellRobot($).readFeaturedPost();
    },
  );

  patrolTest(
    'Scenario: Visitor walks the feed and the profile',
    tags: const ['journey', 'feed'],
    ($) async {
      await $.pumpWidgetAndSettle(const DemoApp());
      await DemoShellRobot($).walkFeedAndProfile();
    },
  );

  patrolTest(
    'Scenario: Visitor posts a Show & Tell note and keeps it after reload',
    tags: const ['journey', 'composer'],
    ($) async {
      await DemoShellRobot(
        $,
      ).postNoteAndReload('Weekend CNC enclosure test fit');
    },
  );
}

void main() => registerMakerCollectiveJourneys();
