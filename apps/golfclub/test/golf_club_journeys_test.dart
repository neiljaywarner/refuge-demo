import 'package:flutter_test/flutter_test.dart';
import 'package:golfclub/src/golf_keys.dart';
import 'package:patrol_finders/patrol_finders.dart';

import 'support/golf_bdd_world.dart';

void main() {
  patrolWidgetTest('Scenario: Guest signs up on the Cedar Hollow tee sheet', ($) async {
    GolfBddWorld.instance.reset(offline: false);
    await GolfBddWorld.instance.pump($.tester);

    expect($('Cedar Hollow Golf Club'), findsOneWidget);
    expect($('Live: shared with everyone'), findsOneWidget);
    expect($(find.bySemanticsIdentifier(GolfKeys.signup('cedar-0750'))), findsOneWidget);

    await $(find.bySemanticsIdentifier(GolfKeys.signup('cedar-0750'))).tap();
    expect($('Signed up'), findsOneWidget);
  });

  patrolWidgetTest('Scenario: Offline tee sheet recovers after Retry', ($) async {
    GolfBddWorld.instance.reset(offline: true);
    await GolfBddWorld.instance.pump($.tester);

    expect($("Can't reach the tee sheet"), findsOneWidget);
    GolfBddWorld.instance.comeBackOnline();
    await $('Retry').tap();
    expect($('Live: shared with everyone'), findsOneWidget);
    expect($('7:50 AM'), findsOneWidget);
  });
}
