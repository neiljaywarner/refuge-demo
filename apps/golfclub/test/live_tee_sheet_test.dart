// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import './step/the_tee_sheet_is.dart';
import './step/i_tap_the_button.dart';
import './step/i_see_text.dart';
import './step/i_dont_see_text.dart';
import './step/i_reload_the_tee_sheet.dart';
import './step/i_see_the_tee_sheet_load_error.dart';

void main() {
  group('''Cedar Hollow tee sheet''', () {
    testWidgets('''A guest signs up for an open tee time''', (tester) async {
      await theTeeSheetIs(tester, 'open');
      await iTapTheButton(tester, 'signup-cedar-0750');
      await iSeeText(tester, 'Signed up');
      await iSeeText(tester, 'Guest Birch');
      await iSeeText(tester, '1/4');
    });
    testWidgets('''The fourth player fills the tee time''', (tester) async {
      await theTeeSheetIs(tester, 'three');
      await iTapTheButton(tester, 'signup-cedar-0750');
      await iSeeText(tester, '4/4');
      await iSeeText(tester, 'Signed up');
    });
    testWidgets('''A tee time that just filled up says so''', (tester) async {
      await theTeeSheetIs(tester, 'race');
      await iTapTheButton(tester, 'signup-cedar-0750');
      await iSeeText(tester, 'That tee time just filled up.');
      await iSeeText(tester, '4/4');
      await iDontSeeText(tester, 'Signed up');
    });
    testWidgets('''Reload keeps the signup''', (tester) async {
      await theTeeSheetIs(tester, 'signed');
      await iReloadTheTeeSheet(tester);
      await iSeeText(tester, 'Signed up');
      await iSeeText(tester, 'Guest Birch');
      await iSeeText(tester, '1/4');
    });
    testWidgets('''A missed server does not invent tee times''', (
      tester,
    ) async {
      await theTeeSheetIs(tester, 'offline');
      await iSeeTheTeeSheetLoadError(tester);
      await iDontSeeText(tester, '7:50 AM');
      await iDontSeeText(tester, 'Sign up');
    });
  });
}
