// ignore_for_file: public_member_api_docs
import 'package:patrol_finders/patrol_finders.dart';
import 'package:refuge_bdd_steps/step/i_open_the_tab.dart' as widget;

Future<void> iOpenTheTab(PatrolTester $, String tab) => widget.iOpenTheTab($.tester, tab);
