// ignore_for_file: public_member_api_docs
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol_finders/patrol_finders.dart';

/// Builds a [PatrolTester] for headless adapter tests (no native automator).
PatrolTester refugePatrolTesterForWidgetTest(WidgetTester widgetTester) =>
    PatrolTester(tester: widgetTester, config: const PatrolTesterConfig());
