import 'package:flutter_test/flutter_test.dart';

import 'run_bdd_finders.dart';

/// Usage: Then I see id {id}
Future<void> iSeeId(WidgetTester tester, String id) async {
  expect(runId(id), findsOneWidget);
}
