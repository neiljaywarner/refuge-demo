import 'dart:convert';

import 'package:demo/src/club_auth/club_gate.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:refuge_core/refuge_core.dart';

/// Pumps the invite-only club sign-in screen for the try-it-out info card scenarios.
///
/// The fake server answers only the public sandbox metadata call, so these scenarios never
/// sign in and never touch a real backend.
abstract final class ClubSandboxBddWorld {
  /// Shows a signed-out [ClubGate] whose server reports self-serve mode as [selfServe].
  static Future<void> pumpSignIn(WidgetTester tester, {required bool selfServe}) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final client = MockClient((request) async {
      if (request.url.path == '/api/v1/club-auth/sandbox') {
        return http.Response(
          jsonEncode({
            'selfServeBootstrap': selfServe,
            'resetNotice': selfServe ? 'Demo resets daily at 3:00 AM CT' : '',
          }),
          200,
        );
      }
      return http.Response(jsonEncode({'error': 'unauthenticated'}), 401);
    });

    await tester.pumpWidget(
      MaterialApp(
        home: ClubGate(
          auth: FirebaseAuthRestClient(apiKey: 'k', httpClient: client),
          membership: ClubMembershipClient(baseUrl: 'https://x.test', httpClient: client),
          safety: ClubSafetyClient(baseUrl: 'https://x.test', httpClient: client),
          onTryDemo: () {},
          readRefreshToken: () => '',
          writeRefreshToken: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();
  }
}
