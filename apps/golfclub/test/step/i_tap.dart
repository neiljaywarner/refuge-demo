import 'package:flutter_test/flutter_test.dart';

import 'golf_bdd_finders.dart';

/// Usage: When I tap {text}
Future<void> iTap(WidgetTester tester, String text) => tapVisible(tester, golfText(text));
