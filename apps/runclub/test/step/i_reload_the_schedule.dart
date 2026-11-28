import 'package:flutter_test/flutter_test.dart';

/// Usage: I reload the schedule
Future<void> iReloadTheSchedule(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Refresh'));
  await tester.pumpAndSettle();
}
