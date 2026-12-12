import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:refuge_bdd_steps/src/refuge_bdd_finders.dart';

/// Usage: Then {id} shows a spinner
Future<void> showsASpinner(WidgetTester tester, String id) async {
  final container = RefugeBddFinders.bySemanticsId(id);
  if (!tester.any(container)) {
    RefugeBddFinders.failMissingSemanticsId(tester, id, action: 'see spinner in');
  }
  final spinner = find.descendant(
    of: container,
    matching: find.byWidgetPredicate(
      (widget) =>
          widget is CircularProgressIndicator ||
          (widget is Icon && widget.icon == Icons.hourglass_empty),
    ),
  );
  expect(spinner, findsOneWidget);
}
