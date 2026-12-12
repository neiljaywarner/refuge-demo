import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:refuge_bdd_steps/src/refuge_bdd_finders.dart';

/// Usage: Then {id} is disabled while busy
Future<void> isDisabledWhileBusy(WidgetTester tester, String id) async {
  final finder = RefugeBddFinders.bySemanticsId(id);
  if (!tester.any(finder)) {
    RefugeBddFinders.failMissingSemanticsId(tester, id, action: 'check disabled on');
  }
  final field = tester.widget<TextField>(
    find.descendant(of: finder, matching: find.byType(TextField)),
  );
  expect(field.enabled, isFalse);
}
