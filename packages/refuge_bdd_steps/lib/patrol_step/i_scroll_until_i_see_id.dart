// ignore_for_file: public_member_api_docs
import 'package:patrol_finders/patrol_finders.dart';
import 'package:refuge_bdd_steps/step/i_scroll_until_i_see_id.dart' as widget;

Future<void> iScrollUntilISeeId(PatrolTester $, String id) =>
    widget.iScrollUntilISeeId($.tester, id);
