import 'package:demo/src/demo_shell.dart';
import 'package:patrol_finders/patrol_finders.dart';

import '../../integration_test/robots/demo_shell_robot.dart';

void main() {
  patrolWidgetTest(
    'Scenario: Visitor reads the featured Show & Tell post',
    tags: const ['journey', 'home'],
    ($) async {
      await $.pumpWidgetAndSettle(const DemoApp());
      await DemoShellRobot($).readFeaturedPost();
    },
  );

  patrolWidgetTest(
    'Scenario: Visitor walks the feed and the profile',
    tags: const ['journey', 'feed'],
    ($) async {
      await $.pumpWidgetAndSettle(const DemoApp());
      await DemoShellRobot($).walkFeedAndProfile();
    },
  );

  patrolWidgetTest(
    'Scenario: Visitor posts a Show & Tell note and keeps it after reload',
    tags: const ['journey', 'composer'],
    ($) async {
      await DemoShellRobot(
        $,
      ).postNoteAndReload('Weekend CNC enclosure test fit');
    },
  );
}
