import 'package:flutter_test/flutter_test.dart';
import 'package:patrol_finders/patrol_finders.dart';
import 'package:runclub/src/run_keys.dart';

import 'support/run_bdd_world.dart';

void main() {
  patrolWidgetTest('Scenario: Guest RSVPs on the Lakeside schedule', ($) async {
    RunBddWorld.instance.reset(offline: false);
    await RunBddWorld.instance.pump($.tester);

    expect($('Lakeside Run Club'), findsOneWidget);
    expect($('Live: shared with everyone'), findsOneWidget);
    expect($('Tuesday 6:00 AM: Track Tuesday'), findsOneWidget);

    await $(find.bySemanticsIdentifier(RunKeys.rsvp('lakeside-tue-steady'))).tap();
    expect($('Going'), findsOneWidget);
  });

  patrolWidgetTest('Scenario: Offline schedule recovers after Retry', ($) async {
    RunBddWorld.instance.reset(offline: true);
    await RunBddWorld.instance.pump($.tester);

    expect($("Can't reach the run schedule"), findsOneWidget);
    RunBddWorld.instance.comeBackOnline();
    await $('Retry').tap();
    expect($('Live: shared with everyone'), findsOneWidget);
    expect($('Easy · 11:00+ /mi'), findsWidgets);
  });
}
