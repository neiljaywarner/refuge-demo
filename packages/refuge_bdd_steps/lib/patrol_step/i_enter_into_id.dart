// ignore_for_file: public_member_api_docs
import 'package:patrol_finders/patrol_finders.dart';
import 'package:refuge_bdd_steps/step/i_enter_into_id.dart' as widget;

Future<void> iEnterIntoId(PatrolTester $, String text, String id) =>
    widget.iEnterIntoId($.tester, text, id);
