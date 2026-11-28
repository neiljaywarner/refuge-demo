import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Usage: the Saturday RSVP moved to Steady
Future<void> theSaturdayRsvpMovedToSteady(WidgetTester tester) async {
  expect(
    find.descendant(
      of: find.byKey(const ValueKey('rsvp-lakeside-sat-easy')),
      matching: find.text("I'm in"),
    ),
    findsOneWidget,
  );
  expect(
    find.descendant(
      of: find.byKey(const ValueKey('rsvp-lakeside-sat-steady')),
      matching: find.text('Going'),
    ),
    findsOneWidget,
  );
}
