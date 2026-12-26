import 'package:flutter_test/flutter_test.dart';
import 'package:refuge_bdd_steps/src/refuge_bdd_step_support.dart';
import 'package:refuge_ui/refuge_ui.dart';

/// Usage: Given sensory mode is {mode}
Future<void> sensoryModeIs(WidgetTester tester, String mode) async {
  await mutateRefugeBddContext(
    tester,
    (context) => context.sensoryMode = SensoryMode.fromName(mode),
  );
}
