import 'package:flutter_test/flutter_test.dart';
import 'package:refuge_bdd_steps/src/refuge_bdd_step_support.dart';

/// Usage: When I tap {id}
Future<void> iTap(WidgetTester tester, String id) async => tapSemanticsId(tester, id);
