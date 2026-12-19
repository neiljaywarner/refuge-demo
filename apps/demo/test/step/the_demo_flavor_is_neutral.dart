import 'package:flutter_test/flutter_test.dart';

import '../support/demo_bdd_world.dart';

/// Usage: Given the demo flavor is neutral
Future<void> theDemoFlavorIsNeutral(WidgetTester tester) => DemoBddWorld.pumpNeutral(tester);
