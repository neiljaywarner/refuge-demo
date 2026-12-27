import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:refuge_core/refuge_core.dart';
import 'package:demo/src/demo_shell.dart';
import 'package:demo/src/demo_entry_widgets.dart';
import 'package:demo/src/club_auth/club_gate.dart';

class FakeBackend {
  final List<String> calls = [];
  String state = 'not_member';
  bool selfServe = false;
  String resetNotice = '';

  /// When set, the space call reports an expired token and the refresh waits for this.
  Completer<void>? heldRefresh;
  bool expired = false;

  late final MockClient client = MockClient((request) async {
    calls.add('${request.method} ${request.url.path}');
    final path = request.url.path;
    final host = request.url.host;

    if (host == 'identitytoolkit.googleapis.com') {
      if (path.endsWith(':signInWithPassword') || path.endsWith(':signUp')) {
        final body = jsonDecode(request.body);
        return http.Response(
          jsonEncode({'idToken': 'id', 'refreshToken': 'r1', 'email': body['email']}),
          200,
        );
      }
      if (path.endsWith(':sendOobCode')) {
        return http.Response('{}', 200);
      }
    }

    if (expired && path == '/api/v1/club-auth/space') {
      return http.Response(jsonEncode({'error': 'unauthenticated'}), 401);
    }

    if (host == 'securetoken.googleapis.com') {
      if (expired) await heldRefresh?.future;
      return http.Response(jsonEncode({'id_token': 'id2', 'refresh_token': 'r2'}), 200);
    }

    if (path.startsWith('/api/v1/club-auth/')) {
      if (path == '/api/v1/club-auth/sandbox') {
        return http.Response(
          jsonEncode({'selfServeBootstrap': selfServe, 'resetNotice': resetNotice}),
          200,
        );
      }
      if (path == '/api/v1/club-auth/me') {
        if (state == 'unverified') {
          return http.Response(jsonEncode({'error': 'email_not_verified'}), 403);
        }
        if (state == 'not_member') {
          return http.Response(jsonEncode({'error': 'not_member'}), 403);
        }
        return http.Response(jsonEncode({'uid': 'me', 'displayName': 'Sunny', 'role': state}), 200);
      }
      if (path == '/api/v1/club-auth/join') {
        final body = jsonDecode(request.body);
        if (body['code'] == 'GOOD') {
          state = 'member';
          return http.Response(
            jsonEncode({'uid': 'me', 'displayName': 'Sunny', 'role': state}),
            200,
          );
        }
        return http.Response(jsonEncode({'error': 'invalid_invite'}), 403);
      }
      if (path == '/api/v1/club-auth/members') {
        return http.Response(
          jsonEncode({
            'items': [
              {'uid': 'me', 'displayName': 'Sunny', 'role': state},
              {'uid': 'u2', 'displayName': 'Pip', 'role': 'member'},
            ],
          }),
          200,
        );
      }
      if (path == '/api/v1/club-auth/invites') {
        if (request.method == 'POST') {
          return http.Response(jsonEncode({'code': 'NEWCODE123456789'}), 201);
        }
        return http.Response(
          jsonEncode({
            'items': [
              {'id': 'i1', 'maxUses': 1, 'usesCount': 0, 'revoked': false},
            ],
          }),
          200,
        );
      }
      if (path == '/api/v1/club-auth/invites/i1/revoke') {
        return http.Response(jsonEncode({'ok': true}), 200);
      }
    }

    return http.Response('Not Found', 404);
  });
}

Future<void> pumpGate(
  WidgetTester tester,
  FakeBackend b, {
  String saved = '',
  List<String>? writes,
  VoidCallback? onTryDemo,
}) async {
  tester.view.physicalSize = const Size(800, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      home: ClubGate(
        auth: FirebaseAuthRestClient(apiKey: 'k', httpClient: b.client),
        membership: ClubMembershipClient(baseUrl: 'https://x.test', httpClient: b.client),
        safety: ClubSafetyClient(baseUrl: 'https://x.test', httpClient: b.client),
        onTryDemo: onTryDemo ?? () {},
        readRefreshToken: () => saved,
        writeRefreshToken: (t) => writes?.add(t),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('1. signed out shows invite message', (tester) async {
    final b = FakeBackend();
    await pumpGate(tester, b);
    expect(find.text('This is an invite-only club.'), findsOneWidget);
    expect(find.byKey(ClubGateKeys.sandboxNotice), findsNothing);
    expect(b.calls, ['GET /api/v1/club-auth/sandbox']);
  });

  testWidgets('sandbox notice stays hidden when self-serve mode is off', (tester) async {
    final b = FakeBackend()
      ..selfServe = false
      ..resetNotice = 'Demo resets daily at 3:00 AM CT';
    await pumpGate(tester, b);
    expect(find.byKey(ClubGateKeys.sandboxNotice), findsNothing);
    expect(find.text('Welcome to the try-it-out club'), findsNothing);
    expect(find.textContaining('practice space'), findsNothing);
    expect(find.textContaining('Every night at 3:00 AM Central'), findsNothing);
  });

  testWidgets('sandbox notice is shown when self-serve mode is on', (tester) async {
    final b = FakeBackend()
      ..selfServe = true
      ..resetNotice = 'Demo resets daily at 3:00 AM CT';
    await pumpGate(tester, b);
    expect(find.byKey(ClubGateKeys.sandboxNotice), findsOneWidget);
    expect(
      tester.widget(find.byKey(ClubGateKeys.sandboxNotice)),
      isA<Card>(),
      reason: 'The notice is an info card, not a single line of text.',
    );
    expect(find.text('Welcome to the try-it-out club'), findsOneWidget);
    // Plain-English explanation of what a "sandbox" is.
    expect(find.textContaining('safe practice space'), findsOneWidget);
    expect(find.textContaining('Some people call a practice space like this'), findsOneWidget);
    expect(find.textContaining('not a permanent club yet'), findsOneWidget);
    // Who becomes Organizer, invite codes, and the no-login option.
    expect(
      find.textContaining('first person who signs in with a verified email becomes the Organizer'),
      findsOneWidget,
    );
    expect(find.textContaining('later visitors need an invite code'), findsOneWidget);
    expect(find.text('Try Interactive Demo (No Login Needed)'), findsOneWidget);
    // Plain-English explanation of the daily reset.
    expect(find.textContaining('Every night at 3:00 AM Central'), findsOneWidget);
    expect(find.textContaining('cleared back to empty'), findsOneWidget);
    expect(find.textContaining('Nothing typed here is permanent'), findsOneWidget);
    expect(find.textContaining('live sandbox'), findsNothing);
  });

  testWidgets('2. sign in flow and join', (tester) async {
    final b = FakeBackend();
    b.state = 'not_member';
    await pumpGate(tester, b);

    await tester.enterText(find.byKey(ClubGateKeys.email), 's@t.com');
    await tester.enterText(find.byKey(ClubGateKeys.password), 'p');
    await tester.tap(find.byKey(ClubGateKeys.signIn));
    await tester.pumpAndSettle();

    expect(find.byKey(ClubGateKeys.inviteCode), findsOneWidget);
    expect(tester.widget<FilledButton>(find.byKey(ClubGateKeys.join)).onPressed, isNull);
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(ClubGateKeys.inviteCode), 'BAD');
    await tester.tap(find.byKey(ClubGateKeys.join));
    await tester.pumpAndSettle();
    expect(
      find.text('That invite code did not work. Ask your organizer for a new one.'),
      findsOneWidget,
    );

    await tester.enterText(find.byKey(ClubGateKeys.inviteCode), 'GOOD');
    await tester.tap(find.byKey(ClubGateKeys.join));
    await tester.pumpAndSettle();
    expect(find.text('Welcome, Sunny'), findsOneWidget);
    expect(find.byKey(ClubGateKeys.createInvite), findsNothing);
  });

  testWidgets('3. organizer actions', (tester) async {
    final b = FakeBackend();
    b.state = 'organizer';
    await pumpGate(tester, b);

    await tester.enterText(find.byKey(ClubGateKeys.email), 's@t.com');
    await tester.enterText(find.byKey(ClubGateKeys.password), 'p');
    await tester.tap(find.byKey(ClubGateKeys.signIn));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(ClubGateKeys.createInvite));
    await tester.pumpAndSettle();
    expect(find.text('NEWCODE123456789'), findsOneWidget);
    await tester.tap(find.text('Revoke'));
    await tester.pumpAndSettle();
    expect(b.calls.contains('POST /api/v1/club-auth/invites/i1/revoke'), isTrue);
  });

  testWidgets('4. create account and verify', (tester) async {
    final b = FakeBackend();
    await pumpGate(tester, b);

    await tester.enterText(find.byKey(ClubGateKeys.email), 'v@t.com');
    await tester.enterText(find.byKey(ClubGateKeys.password), 'p');
    await tester.tap(find.byKey(ClubGateKeys.createAccount));
    await tester.pumpAndSettle();

    expect(find.text('I Verified My Email'), findsOneWidget);
    b.state = 'member';
    await tester.tap(find.byKey(ClubGateKeys.checkVerified));
    await tester.pumpAndSettle();
    expect(find.text('Welcome, Sunny'), findsOneWidget);
    expect(b.calls.any((c) => c == 'POST /v1/token'), isTrue);
  });

  testWidgets('5. token restoration and sign out', (tester) async {
    final b = FakeBackend();
    b.state = 'member';
    final writes = <String>[];
    await pumpGate(tester, b, saved: 'r0', writes: writes);

    expect(find.text('Welcome, Sunny'), findsOneWidget);
    expect(writes.contains('r2'), isTrue);

    await tester.tap(find.byKey(ClubGateKeys.signOut));
    await tester.pumpAndSettle();
    expect(writes.contains(''), isTrue);
    expect(find.byKey(ClubGateKeys.signIn), findsOneWidget);
  });

  testWidgets('sign out during a token refresh stays signed out', (tester) async {
    final b = FakeBackend()..state = 'member';
    final writes = <String>[];
    await pumpGate(tester, b, saved: 'r0', writes: writes);
    b
      ..expired = true
      ..heldRefresh = Completer<void>();
    await tester.tap(find.text('Try Again'));
    await tester.pump();
    await tester.tap(find.byKey(ClubGateKeys.signOut));
    await tester.pump();
    b.heldRefresh!.complete();
    await tester.pumpAndSettle();
    expect(writes.last, isEmpty);
    expect(find.byKey(ClubGateKeys.signOut), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('6. forgot password', (tester) async {
    final b = FakeBackend();
    await pumpGate(tester, b);
    await tester.tap(find.byKey(ClubGateKeys.forgotPassword));
    await tester.pumpAndSettle();
    expect(find.text('If that email has an account, a reset link is on its way.'), findsOneWidget);
  });

  testWidgets('7. DemoApp integration', (tester) async {
    final b = FakeBackend();
    await tester.pumpWidget(
      DemoApp(
        store: .memory(),
        initialUri: Uri.parse('https://kpop.example.com/'),
        clubAuth: FirebaseAuthRestClient(apiKey: 'k', httpClient: b.client),
        clubMembership: ClubMembershipClient(httpClient: b.client),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(ClubGate), findsOneWidget);
    await tester.tap(find.byKey(ClubGateKeys.tryDemo));
    await tester.pumpAndSettle();

    expect(find.byKey(DemoEntryKeys.demoBanner), findsOneWidget);
    expect(find.byType(ClubGate), findsNothing);
    expect(b.calls.where((call) => call != 'GET /api/v1/club-auth/sandbox'), isEmpty);
  });

  testWidgets('verify email screen starts at the top with padding on a phone', (tester) async {
    final b = FakeBackend()..selfServe = true;
    await pumpGate(tester, b);
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(ClubGateKeys.email), 'v@t.com');
    await tester.enterText(find.byKey(ClubGateKeys.password), 'secret1');
    // On a phone the tall info card pushes Create Account below the fold, so reaching it scrolls.
    await tester.ensureVisible(find.byKey(ClubGateKeys.createAccount));
    await tester.pumpAndSettle();
    b.state = 'unverified';
    await tester.tap(find.byKey(ClubGateKeys.createAccount));
    await tester.pumpAndSettle();

    expect(find.text('I Verified My Email'), findsOneWidget);
    expect(find.byType(SafeArea), findsWidgets);
    final titleTop = tester.getTopLeft(find.text('Starlight Listening Club')).dy;
    expect(titleTop, greaterThanOrEqualTo(32));
    expect(tester.getTopLeft(find.byKey(ClubGateKeys.sandboxNotice)).dy, greaterThan(titleTop));
  });
}
