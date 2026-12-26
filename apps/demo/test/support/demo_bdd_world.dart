import 'package:demo/src/demo_shell.dart';
import 'package:flutter_test/flutter_test.dart';

/// In-memory demo shell used by generated BDD widget tests.
abstract final class DemoBddWorld {
  /// Pumps a fresh neutral [DemoApp] with an isolated memory store.
  static Future<void> pumpNeutral(WidgetTester tester) async {
    await tester.pumpWidget(DemoApp(store: DemoLocalStore.memory()));
    await tester.pumpAndSettle();
  }
}
