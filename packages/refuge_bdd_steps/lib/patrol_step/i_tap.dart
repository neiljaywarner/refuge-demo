// ignore_for_file: public_member_api_docs
import 'package:patrol_finders/patrol_finders.dart';
import 'package:refuge_bdd_steps/step/i_tap.dart' as widget;

/// Usage: When I tap {id}
Future<void> iTap(PatrolTester $, String id) => widget.iTap($.tester, id);
