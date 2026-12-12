// ignore_for_file: public_member_api_docs
import 'package:patrol_finders/patrol_finders.dart';
import 'package:refuge_bdd_steps/step/i_see_semantics_label_on.dart' as widget;

Future<void> iSeeSemanticsLabelOn(PatrolTester $, String label, String id) =>
    widget.iSeeSemanticsLabelOn($.tester, label, id);
