// ignore_for_file: public_member_api_docs
import 'package:patrol_finders/patrol_finders.dart';
import 'package:refuge_bdd_steps/step/is_disabled_while_busy.dart' as widget;

Future<void> isDisabledWhileBusy(PatrolTester $, String id) =>
    widget.isDisabledWhileBusy($.tester, id);
