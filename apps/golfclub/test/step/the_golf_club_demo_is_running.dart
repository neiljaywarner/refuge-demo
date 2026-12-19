import 'package:flutter_test/flutter_test.dart';

import '../support/golf_bdd_world.dart';

/// Usage: Given the golf club demo is running
Future<void> theGolfClubDemoIsRunning(WidgetTester tester) async {
  GolfBddWorld.instance.reset(offline: false);
  await GolfBddWorld.instance.pump(tester);
}
