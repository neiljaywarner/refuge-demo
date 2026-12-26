import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:refuge_bdd_steps/src/refuge_bdd_finders.dart';

/// Usage: When I scroll until I see {id}
Future<void> iScrollUntilISeeId(WidgetTester tester, String id) async {
  final finder = RefugeBddFinders.bySemanticsId(id);
  const attempts = 24;
  for (var i = 0; i < attempts; i++) {
    await tester.pump(const Duration(milliseconds: 16));
    if (tester.any(finder)) {
      await tester.pump();
      return;
    }
    final scrollables = find.byType(Scrollable);
    if (!tester.any(scrollables)) {
      break;
    }
    await tester.drag(scrollables.first, const Offset(0, -240));
    await tester.pump(const Duration(milliseconds: 100));
  }
  RefugeBddFinders.failMissingSemanticsId(tester, id, action: 'scroll until seeing');
}
