import 'package:flutter_test/flutter_test.dart';
import 'package:refuge_bdd_steps/src/refuge_bdd_finders.dart';

/// Usage: Then I see semantics label {label} on {id}
Future<void> iSeeSemanticsLabelOn(WidgetTester tester, String label, String id) async {
  final finder = RefugeBddFinders.bySemanticsId(id);
  if (!tester.any(finder)) {
    RefugeBddFinders.failMissingSemanticsId(tester, id, action: 'read semantics label on');
  }
  expect(tester.getSemantics(finder).label, label);
}
