// ignore_for_file: public_member_api_docs
import 'package:patrol_finders/patrol_finders.dart';
import 'package:refuge_bdd_steps/step/i_dont_see_id.dart' as widget;

/// Usage: Then I don't see {id}
Future<void> iDontSeeId(PatrolTester $, String id) => widget.iDontSeeId($.tester, id);
