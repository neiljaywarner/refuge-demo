import 'package:demo/src/club_auth/club_gate.dart';
import 'package:flutter_test/flutter_test.dart';

/// Usage: Then the try-it-out info card is hidden
Future<void> theTryitoutInfoCardIsHidden(WidgetTester tester) async {
  expect(find.byKey(ClubGateKeys.sandboxNotice), findsNothing);
  expect(find.textContaining('practice space'), findsNothing);
  expect(find.bySemanticsIdentifier('club_sandbox_notice'), findsNothing);
}
