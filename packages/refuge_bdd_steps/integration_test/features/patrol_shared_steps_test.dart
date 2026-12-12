// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';

import 'package:refuge_bdd_steps/patrol_step/the_app_is_running_as_tenant.dart';
import 'package:refuge_bdd_steps/patrol_step/i_am_signed_in_as_the_demo_member.dart';
import 'package:refuge_bdd_steps/patrol_step/i_open_the_tab.dart';
import 'package:refuge_bdd_steps/patrol_step/i_see.dart';

void main() {
  group('''Patrol BDD smoke for shared semantics steps''', () {
    patrolTest('''Tenant feed tab via Patrol''', ($) async {
      await theAppIsRunningAsTenant($, 'belong');
      await iAmSignedInAsTheDemoMember($);
      await iOpenTheTab($, 'home');
      await iSee($, 'feed_tab');
    });
  });
}
