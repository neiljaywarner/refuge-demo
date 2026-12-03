import 'package:flutter_test/flutter_test.dart';

/// Usage: I reload the tee sheet
Future<void> iReloadTheTeeSheet(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Refresh'));
  await tester.pumpAndSettle();
}
