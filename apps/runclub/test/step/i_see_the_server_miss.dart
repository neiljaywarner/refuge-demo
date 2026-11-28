import 'package:flutter_test/flutter_test.dart';
import 'package:runclub/src/schedule.dart';

/// Usage: I see the server miss
Future<void> iSeeTheServerMiss(WidgetTester tester) async {
  expect(find.text(cantReachServerMessage), findsOneWidget);
  expect(find.text('Live'), findsNothing);
  expect(find.textContaining('going'), findsNothing);
}
