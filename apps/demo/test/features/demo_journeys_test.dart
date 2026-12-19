// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

import 'package:flutter_test/flutter_test.dart';

import './../step/the_demo_flavor_is_neutral.dart';
import './../step/i_see.dart';
import './../step/i_see_id.dart';
import './../step/i_tap_id.dart';
import './../step/i_enter_into_id.dart';
import './../step/i_tap.dart';

void main() {
  group('''Neutral demo journeys''', () {
    testWidgets('''Home shows the maker collective and seeded spaces''', (tester) async {
      await theDemoFlavorIsNeutral(tester);
      await iSee(tester, 'Northstar Maker Collective');
      await iSee(tester, 'Show & Tell');
      await iSee(tester, 'Workshop Notes');
      await iSeeId(tester, 'composer_post_button');
    });
    testWidgets('''Visitor walks Feed and Profile''', (tester) async {
      await theDemoFlavorIsNeutral(tester);
      await iTapId(tester, 'demo_nav_feed');
      await iSee(tester, 'Checklist for organizing shared shop benches');
      await iTapId(tester, 'demo_nav_profile');
      await iSee(tester, 'Maya Chen');
      await iSee(tester, '@maya_builds');
    });
    testWidgets('''Visitor posts a Show and Tell note''', (tester) async {
      await theDemoFlavorIsNeutral(tester);
      await iEnterIntoId(tester, 'Weekend CNC enclosure test fit', 'composer_post_input');
      await iTapId(tester, 'composer_post_button');
      await iSee(tester, 'Weekend CNC enclosure test fit');
      await iSee(tester, 'Quiet workspace setup for weekend electronics projects');
    });
    testWidgets('''Visitor sends a direct message to a seeded person''', (tester) async {
      await theDemoFlavorIsNeutral(tester);
      await iTap(tester, 'To Alex Rivera');
      await iEnterIntoId(tester, 'Can I borrow the laser jig on Saturday?', 'dm_message_input');
      await iTapId(tester, 'dm_message_button');
      await iSee(tester, 'Can I borrow the laser jig on Saturday?');
      await iSee(tester, 'To Alex Rivera');
    });
  });
}
