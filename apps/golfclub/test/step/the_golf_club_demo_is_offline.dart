import 'package:flutter_test/flutter_test.dart';

import '../support/golf_bdd_world.dart';

/// Usage: Given the golf club demo is offline
Future<void> theGolfClubDemoIsOffline(WidgetTester tester) async {
  GolfBddWorld.instance.reset(offline: true);
  await GolfBddWorld.instance.pump(tester);
}
