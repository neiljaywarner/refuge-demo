import 'package:flutter_test/flutter_test.dart';
import 'package:refuge_bdd_steps/src/refuge_bdd_finders.dart';

/// Usage: When I enter {text} into {id}
Future<void> iEnterIntoId(WidgetTester tester, String text, String id) async {
  final finder = RefugeBddFinders.bySemanticsId(id);
  if (!tester.any(finder)) {
    RefugeBddFinders.failMissingSemanticsId(tester, id, action: 'enter text into');
  }
  await tester.enterText(finder, text);
  await tester.pumpAndSettle();
}
