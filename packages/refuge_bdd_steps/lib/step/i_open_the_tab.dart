import 'package:flutter_test/flutter_test.dart';
import 'package:refuge_bdd_steps/src/refuge_bdd_context.dart';
import 'package:refuge_bdd_steps/src/refuge_bdd_step_support.dart';

/// Usage: When I open the {tab} tab
Future<void> iOpenTheTab(WidgetTester tester, String tab) async {
  final id = RefugeBddContext.semanticsIdForTab(tab);
  await tapSemanticsId(tester, id);
}
