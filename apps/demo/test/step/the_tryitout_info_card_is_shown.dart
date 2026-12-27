import 'package:demo/src/club_auth/club_gate.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Usage: Then the try-it-out info card is shown
Future<void> theTryitoutInfoCardIsShown(WidgetTester tester) async {
  final card = find.byKey(ClubGateKeys.sandboxNotice);
  expect(card, findsOneWidget);
  expect(tester.widget(card), isA<Card>());
  expect(find.bySemanticsIdentifier('club_sandbox_notice'), findsOneWidget);
  expect(find.text('Welcome to the try-it-out club'), findsOneWidget);
}
