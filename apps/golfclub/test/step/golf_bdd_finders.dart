import 'package:flutter_test/flutter_test.dart';

/// Finds a widget by visible text.
Finder golfText(String text) => find.text(text);

/// Finds a widget by the published semantics id.
Finder golfId(String id) => find.bySemanticsIdentifier(id);

/// Scrolls [finder] into view, then taps it.
///
/// Offline screens can show more than one "Retry" (chip + empty card).
Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  final target = finder.evaluate().length > 1 ? finder.first : finder;
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}
