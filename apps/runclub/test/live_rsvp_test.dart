// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import './step/the_schedule_is.dart';
import './step/i_tap_the_rsvp.dart';
import './step/i_see_text.dart';
import './step/the_saturday_rsvp_moved_to_steady.dart';
import './step/i_reload_the_schedule.dart';
import './step/i_see_the_server_miss.dart';

void main() {
  group('''Lakeside run club RSVPs''', () {
    testWidgets('''A guest RSVPs to a pace group''', (tester) async {
      await theScheduleIs(tester, 'empty');
      await iTapTheRsvp(tester, 'rsvp-lakeside-sat-easy');
      await iSeeText(tester, 'Going');
      await iSeeText(tester, 'Guest Willow');
      await iSeeText(tester, '1 going');
      await iSeeText(tester, 'Live');
    });
    testWidgets(
      '''Moving pace groups keeps a single RSVP and updates the count''',
      (tester) async {
        await theScheduleIs(tester, 'easy');
        await iTapTheRsvp(tester, 'rsvp-lakeside-sat-steady');
        await theSaturdayRsvpMovedToSteady(tester);
        await iSeeText(tester, 'Guest Willow');
        await iSeeText(tester, '1 going');
      },
    );
    testWidgets('''Reload keeps the RSVP''', (tester) async {
      await theScheduleIs(tester, 'steady');
      await iReloadTheSchedule(tester);
      await iSeeText(tester, 'Going');
      await iSeeText(tester, 'Guest Willow');
      await iSeeText(tester, '1 going');
    });
    testWidgets('''A missed server shows no made-up counts''', (tester) async {
      await theScheduleIs(tester, 'offline');
      await iSeeTheServerMiss(tester);
    });
  });
}
