import 'package:flutter_test/flutter_test.dart';

import 'demo_bdd_finders.dart';

/// Usage: When I tap id {id}
Future<void> iTapId(WidgetTester tester, String id) => tapVisible(tester, demoId(id));
