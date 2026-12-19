import 'package:flutter_test/flutter_test.dart';

import '../support/golf_bdd_world.dart';

/// Usage: When the golf club demo comes back online
Future<void> theGolfClubDemoComesBackOnline(WidgetTester tester) async {
  GolfBddWorld.instance.comeBackOnline();
}
