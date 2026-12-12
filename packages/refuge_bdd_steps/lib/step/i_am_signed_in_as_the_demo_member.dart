import 'package:flutter_test/flutter_test.dart';
import 'package:refuge_bdd_steps/src/refuge_bdd_step_support.dart';

/// Usage: Given I am signed in as the demo member
Future<void> iAmSignedInAsTheDemoMember(WidgetTester tester) async {
  await mutateRefugeBddContext(tester, (context) => context.signedIn = true);
}
