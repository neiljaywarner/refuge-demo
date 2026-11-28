import 'package:flutter_test/flutter_test.dart';

/// Usage: I see the tee sheet load error
Future<void> iSeeTheTeeSheetLoadError(WidgetTester tester) async {
  expect(find.text("Couldn't load the tee sheet."), findsOneWidget);
}
