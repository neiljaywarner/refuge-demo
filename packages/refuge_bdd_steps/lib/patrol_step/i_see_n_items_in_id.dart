// ignore_for_file: public_member_api_docs
import 'package:patrol_finders/patrol_finders.dart';
import 'package:refuge_bdd_steps/step/i_see_n_items_in_id.dart' as widget;

Future<void> iSeeNItemsInId(PatrolTester $, int n, String id) =>
    widget.iSeeNItemsInId($.tester, n, id);
