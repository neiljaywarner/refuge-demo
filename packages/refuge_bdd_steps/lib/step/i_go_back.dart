import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Usage: When I go back
Future<void> iGoBack(WidgetTester tester) async {
  final navigator = tester.state<NavigatorState>(find.byType(Navigator));
  navigator.pop();
  await tester.pumpAndSettle();
}
