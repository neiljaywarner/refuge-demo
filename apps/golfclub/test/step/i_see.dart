import 'package:flutter_test/flutter_test.dart';

import 'golf_bdd_finders.dart';

/// Usage: Then I see {text}
Future<void> iSee(WidgetTester tester, String text) async {
  expect(golfText(text), findsWidgets);
}
