import 'package:flutter_test/flutter_test.dart';
import 'package:refuge_bdd_steps/src/refuge_bdd_step_support.dart';

/// Usage: Given the device is offline
Future<void> theDeviceIsOffline(WidgetTester tester) async {
  await mutateRefugeBddContext(tester, (context) => context.online = false);
}
