import 'package:flutter_test/flutter_test.dart';
import 'package:refuge_bdd_steps/src/refuge_bdd_context.dart';
import 'package:refuge_bdd_steps/src/refuge_bdd_step_support.dart';

/// Usage: Given the app is running as tenant {slug}
Future<void> theAppIsRunningAsTenant(WidgetTester tester, String slug) async {
  final ctx = RefugeBddContext(tenant: tenantPackForSlug(slug));
  await pumpRefugeBddFixture(tester, context: ctx);
}
