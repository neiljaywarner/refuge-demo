import 'package:flutter_test/flutter_test.dart';
import 'package:refuge_bdd_steps/src/refuge_bdd_step_support.dart';

/// Usage: Given font scale is {scale}
Future<void> fontScaleIs(WidgetTester tester, double scale) async {
  await mutateRefugeBddContext(tester, (context) => context.fontScale = scale);
}
