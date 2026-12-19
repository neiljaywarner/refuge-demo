import 'package:flutter_test/flutter_test.dart';

import '../support/run_bdd_world.dart';

/// Usage: Given the run club demo is running
Future<void> theRunClubDemoIsRunning(WidgetTester tester) async {
  RunBddWorld.instance.reset(offline: false);
  await RunBddWorld.instance.pump(tester);
}
