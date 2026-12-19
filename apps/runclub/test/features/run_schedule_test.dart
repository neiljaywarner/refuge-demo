// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

import 'package:flutter_test/flutter_test.dart';

import './../step/the_run_club_demo_is_running.dart';
import './../step/i_see.dart';
import './../step/i_see_id.dart';
import './../step/i_tap_id.dart';
import './../step/the_run_club_demo_is_offline.dart';
import './../step/the_run_club_demo_comes_back_online.dart';
import './../step/i_tap.dart';

void main() {
  group('''Lakeside Run Club schedule''', () {
    testWidgets('''Guest sees this week's group runs''', (tester) async {
      await theRunClubDemoIsRunning(tester);
      await iSee(tester, 'Lakeside Run Club');
      await iSee(tester, 'Live: shared with everyone');
      await iSeeId(tester, 'run_app_title');
      await iSee(tester, 'Tuesday 6:00 AM: Track Tuesday');
      await iSee(tester, "I'm in");
    });
    testWidgets('''Guest RSVPs to a pace group''', (tester) async {
      await theRunClubDemoIsRunning(tester);
      await iTapId(tester, 'run_rsvp_lakeside-tue-steady');
      await iSee(tester, 'Going');
    });
    testWidgets('''Offline schedule offers Retry''', (tester) async {
      await theRunClubDemoIsOffline(tester);
      await iSee(tester, "Can't reach the run schedule");
      await iSeeId(tester, 'run_offline_card');
      await theRunClubDemoComesBackOnline(tester);
      await iTap(tester, 'Retry');
      await iSee(tester, 'Live: shared with everyone');
      await iSee(tester, 'Easy · 11:00+ /mi');
    });
  });
}
