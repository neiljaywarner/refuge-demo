import 'package:flutter_test/flutter_test.dart';

/// Finds a widget by visible text or by `Semantics.identifier`.
Finder demoText(String text) => find.text(text);

/// Finds a widget by the published semantics id.
Finder demoId(String id) => find.bySemanticsIdentifier(id);

/// Scrolls [finder] into view when a scrollable ancestor exists, then taps it.
Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}
