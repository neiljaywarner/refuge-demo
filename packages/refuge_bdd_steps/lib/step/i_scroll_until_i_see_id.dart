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
      await tester.pumpAndSettle();
      return;
    }
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -240));
    await tester.pumpAndSettle();
  }
  RefugeBddFinders.failMissingSemanticsId(tester, id, action: 'scroll until seeing');
}
