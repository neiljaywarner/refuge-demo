import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:refuge_bdd_steps/src/refuge_bdd_finders.dart';

/// Usage: Then I see {n} items in {id}
Future<void> iSeeNItemsInId(WidgetTester tester, int n, String id) async {
  final container = RefugeBddFinders.bySemanticsId(id);
  if (!tester.any(container)) {
    RefugeBddFinders.failMissingSemanticsId(tester, id, action: 'count items in');
  }
  expect(find.descendant(of: container, matching: find.byType(ListTile)), findsNWidgets(n));
}
