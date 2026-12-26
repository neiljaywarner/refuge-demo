import 'package:flutter_test/flutter_test.dart';

import '../support/run_bdd_world.dart';

/// Usage: When the run club demo comes back online
Future<void> theRunClubDemoComesBackOnline(WidgetTester tester) async {
  RunBddWorld.instance.comeBackOnline();
}
