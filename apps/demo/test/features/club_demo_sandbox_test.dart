// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

import 'package:flutter_test/flutter_test.dart';

import '../step/the_club_signin_screen_is_shown_with_selfserve_mode_off.dart';
import '../step/the_tryitout_info_card_is_hidden.dart';
import '../step/the_club_signin_screen_is_shown_with_selfserve_mode_on.dart';
import '../step/the_tryitout_info_card_is_shown.dart';
import '../step/i_see_text_containing.dart';
import './../step/i_see.dart';

void main() {
  group('''Try-it-out club notice''', () {
    testWidgets('''The info card stays hidden when self-serve mode is off''', (tester) async {
      await theClubSigninScreenIsShownWithSelfserveModeOff(tester);
      await theTryitoutInfoCardIsHidden(tester);
    });
    testWidgets('''The info card explains the practice space in plain English''', (tester) async {
      await theClubSigninScreenIsShownWithSelfserveModeOn(tester);
      await theTryitoutInfoCardIsShown(tester);
      await iSeeTextContaining(tester, 'safe practice space');
      await iSeeTextContaining(tester, 'not a permanent club yet');
    });
    testWidgets('''The info card explains who becomes Organizer and how others join''', (
      tester,
    ) async {
      await theClubSigninScreenIsShownWithSelfserveModeOn(tester);
      await iSeeTextContaining(
        tester,
        'first person who signs in with a verified email becomes the Organizer',
      );
      await iSeeTextContaining(tester, 'invite code');
      await iSee(tester, 'Try Interactive Demo (No Login Needed)');
    });
    testWidgets('''The info card explains what the daily reset clears''', (tester) async {
      await theClubSigninScreenIsShownWithSelfserveModeOn(tester);
      await iSeeTextContaining(tester, 'Every night at 3:00 AM Central');
      await iSeeTextContaining(tester, 'cleared back to empty');
      await iSeeTextContaining(tester, 'Nothing typed here is permanent');
    });
  });
}
