// ignore_for_file: public_member_api_docs
import 'package:patrol_finders/patrol_finders.dart';
import 'package:refuge_bdd_steps/step/sensory_mode_is.dart' as widget;

Future<void> sensoryModeIs(PatrolTester $, String mode) => widget.sensoryModeIs($.tester, mode);
