import 'package:flutter_test/flutter_test.dart';

/// Usage: Then I see text containing {'safe practice space'}
Future<void> iSeeTextContaining(WidgetTester tester, String param1) async {
  expect(find.textContaining(param1), findsWidgets);
}
