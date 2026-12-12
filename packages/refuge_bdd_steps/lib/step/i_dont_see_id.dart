import 'package:flutter_test/flutter_test.dart';
import 'package:refuge_bdd_steps/src/refuge_bdd_step_support.dart';

/// Usage: Then I don't see {id}
Future<void> iDontSeeId(WidgetTester tester, String id) async =>
    expectSemanticsIdHidden(tester, id);
