// ignore_for_file: public_member_api_docs
import 'package:patrol_finders/patrol_finders.dart';
import 'package:refuge_bdd_steps/step/the_app_is_running_as_tenant.dart' as widget;

Future<void> theAppIsRunningAsTenant(PatrolTester $, String slug) =>
    widget.theAppIsRunningAsTenant($.tester, slug);
