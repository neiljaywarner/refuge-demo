import 'package:flutter_test/flutter_test.dart';
import 'package:refuge_bdd_steps/patrol_step/i_open_the_tab.dart';
import 'package:refuge_bdd_steps/patrol_step/i_see.dart';
import 'package:refuge_bdd_steps/patrol_step/refuge_patrol_step_support.dart';
import 'package:refuge_bdd_steps/patrol_step/the_app_is_running_as_tenant.dart';
import 'package:refuge_bdd_steps/step/i_am_signed_in_as_the_demo_member.dart' as widget;
import 'package:refuge_testing/refuge_testing.dart';

void main() {
  testWidgets('patrol adapters delegate to widget steps', (widgetTester) async {
    final $ = refugePatrolTesterForWidgetTest(widgetTester);
    await theAppIsRunningAsTenant($, 'belong');
    await widget.iAmSignedInAsTheDemoMember($.tester);
    await iOpenTheTab($, 'home');
    await iSee($, RefugeSemantics.feedTab);
  });
}
