import 'package:flutter_test/flutter_test.dart';

import '../support/run_bdd_world.dart';

/// Usage: Given the run club demo is offline
Future<void> theRunClubDemoIsOffline(WidgetTester tester) async {
  RunBddWorld.instance.reset(offline: true);
  await RunBddWorld.instance.pump(tester);
}
