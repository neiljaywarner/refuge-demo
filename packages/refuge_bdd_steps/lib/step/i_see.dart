import 'package:flutter_test/flutter_test.dart';
import 'package:refuge_bdd_steps/src/refuge_bdd_step_support.dart';

/// Usage: Then I see {id}
Future<void> iSee(WidgetTester tester, String id) async => expectSemanticsIdVisible(tester, id);
