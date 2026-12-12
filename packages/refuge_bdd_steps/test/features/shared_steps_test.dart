// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:refuge_bdd_steps/step/the_app_is_running_as_tenant.dart';
import 'package:refuge_bdd_steps/step/i_am_signed_in_as_the_demo_member.dart';
import 'package:refuge_bdd_steps/step/i_open_the_tab.dart';
import 'package:refuge_bdd_steps/step/i_see.dart';
import 'package:refuge_bdd_steps/step/sensory_mode_is.dart';
import 'package:refuge_bdd_steps/step/i_tap.dart';
import 'package:refuge_bdd_steps/step/shows_a_spinner.dart';
import 'package:refuge_bdd_steps/step/is_disabled_while_busy.dart';
import 'package:refuge_bdd_steps/step/i_see_semantics_label_on.dart';

void main() {
  group('''Shared steps work for any tenant''', () {
    testWidgets('''Same feature, different tenant ('belong')''', (tester) async {
      await theAppIsRunningAsTenant(tester, 'belong');
      await iAmSignedInAsTheDemoMember(tester);
      await iOpenTheTab(tester, 'home');
      await iSee(tester, 'feed_tab');
    });
    testWidgets('''Same feature, different tenant ('bema')''', (tester) async {
      await theAppIsRunningAsTenant(tester, 'bema');
      await iAmSignedInAsTheDemoMember(tester);
      await iOpenTheTab(tester, 'home');
      await iSee(tester, 'feed_tab');
    });
    testWidgets('''Semantics label and spinner while busy''', (tester) async {
      await theAppIsRunningAsTenant(tester, 'belong');
      await sensoryModeIs(tester, 'sage');
      await iTap(tester, 'sensory_theme_toggle_button');
      await showsASpinner(tester, 'feed_tab');
      await isDisabledWhileBusy(tester, 'reflection_composer');
      await iSeeSemanticsLabelOn(tester, 'Feed', 'feed_tab');
    });
  });
}
