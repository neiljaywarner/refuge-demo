import 'package:flutter_test/flutter_test.dart';

import '../support/club_sandbox_bdd_world.dart';

/// Usage: Given the club sign-in screen is shown with self-serve mode on
Future<void> theClubSigninScreenIsShownWithSelfserveModeOn(WidgetTester tester) =>
    ClubSandboxBddWorld.pumpSignIn(tester, selfServe: true);
