// Match the workspace Flutter SDK import on older Flutter releases.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'demo_bdd_finders.dart';

/// Usage: When I enter {text} into id {id}
Future<void> iEnterIntoId(WidgetTester tester, String text, String id) async {
  final field = find.descendant(of: demoId(id), matching: find.byType(TextField));
  await tester.ensureVisible(field);
  await tester.enterText(field, text);
  await tester.pumpAndSettle();
}
