// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

import 'package:flutter_test/flutter_test.dart';

import './../step/the_golf_club_demo_is_running.dart';
import './../step/i_see.dart';
import './../step/i_see_id.dart';
import './../step/i_tap_id.dart';
import './../step/the_golf_club_demo_is_offline.dart';
import './../step/the_golf_club_demo_comes_back_online.dart';
import './../step/i_tap.dart';

void main() {
  group('''Cedar Hollow tee sheet''', () {
    testWidgets('''Guest sees the live Saturday tee sheet''', (tester) async {
      await theGolfClubDemoIsRunning(tester);
      await iSee(tester, 'Cedar Hollow Golf Club');
      await iSee(tester, 'Live: shared with everyone');
      await iSeeId(tester, 'golf_app_title');
      await iSee(tester, 'Sign up');
    });
    testWidgets('''Guest signs up for an open tee time''', (tester) async {
      await theGolfClubDemoIsRunning(tester);
      await iTapId(tester, 'golf_signup_cedar-0750');
      await iSee(tester, 'Signed up');
    });
    testWidgets('''Offline tee sheet offers Retry''', (tester) async {
      await theGolfClubDemoIsOffline(tester);
      await iSee(tester, "Can't reach the tee sheet");
      await iSeeId(tester, 'golf_offline_card');
      await theGolfClubDemoComesBackOnline(tester);
      await iTap(tester, 'Retry');
      await iSee(tester, 'Live: shared with everyone');
      await iSee(tester, '7:50 AM');
    });
  });
}
