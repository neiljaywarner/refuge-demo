import 'package:flutter_test/flutter_test.dart';

import 'demo_bdd_finders.dart';

/// Usage: When I tap {text}
Future<void> iTap(WidgetTester tester, String text) => tapVisible(tester, demoText(text));
