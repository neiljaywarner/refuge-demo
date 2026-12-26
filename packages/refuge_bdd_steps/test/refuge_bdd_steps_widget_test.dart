import 'package:flutter_test/flutter_test.dart';
import 'package:refuge_bdd_steps/src/refuge_bdd_context.dart';
import 'package:refuge_bdd_steps/step/i_am_signed_in_as_the_demo_member.dart';
import 'package:refuge_bdd_steps/step/i_open_the_tab.dart';
import 'package:refuge_bdd_steps/step/i_see.dart';
import 'package:refuge_bdd_steps/step/i_see_n_items_in_id.dart';
import 'package:refuge_bdd_steps/step/i_see_semantics_label_on.dart';
import 'package:refuge_bdd_steps/step/is_disabled_while_busy.dart';
import 'package:refuge_bdd_steps/step/shows_a_spinner.dart';
import 'package:refuge_bdd_steps/step/i_tap.dart';
import 'package:refuge_bdd_steps/step/the_app_is_running_as_tenant.dart';
import 'package:refuge_bdd_steps/step/the_device_is_offline.dart';
import 'package:refuge_testing/refuge_testing.dart';

void main() {
  testWidgets('tenant outline steps see feed_tab', (tester) async {
    for (final slug in ['belong', 'bema']) {
      await theAppIsRunningAsTenant(tester, slug);
      await iAmSignedInAsTheDemoMember(tester);
      await iOpenTheTab(tester, 'home');
      await iSee(tester, RefugeSemantics.feedTab);
    }
  });

  testWidgets('busy spinner and disabled composer', (tester) async {
    await theAppIsRunningAsTenant(tester, 'belong');
    await iTap(tester, RefugeSemantics.sensoryThemeToggleButton);
    await showsASpinner(tester, RefugeSemantics.feedTab);
    await isDisabledWhileBusy(tester, RefugeSemantics.reflectionComposer);
    await iSeeSemanticsLabelOn(tester, 'Feed', RefugeSemantics.feedTab);
  });

  testWidgets('signed in member sees feed items', (tester) async {
    await theAppIsRunningAsTenant(tester, 'belong');
    await iAmSignedInAsTheDemoMember(tester);
    await iSeeNItemsInId(tester, 2, RefugeSemantics.feedTab);
  });

  testWidgets('offline banner shows when device is offline', (tester) async {
    await theAppIsRunningAsTenant(tester, 'belong');
    await theDeviceIsOffline(tester);
    expect(find.text('Offline'), findsOneWidget);
  });

  test('tab semantics map covers home', () {
    expect(RefugeBddContext.semanticsIdForTab('home'), RefugeSemantics.bottomNavTabHome);
  });
}
