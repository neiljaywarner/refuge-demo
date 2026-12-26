import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:refuge_core/refuge_core.dart';
import 'package:demo/src/club_auth/club_safety_panel.dart';

class MockBackend {
  final List<String> calls = [];
  bool paused = false;
  bool muted = false;
  bool dmEnabled = false;

  late final MockClient client;

  MockBackend() {
    client = MockClient((request) async {
      final path = request.url.path;
      calls.add('${request.method} $path');

      if (request.method == 'GET' && path == '/api/v1/club-auth/space') {
        return http.Response(
          jsonEncode({'paused': paused, 'dmEnabled': dmEnabled, 'dmOptIn': false, 'muted': muted}),
          200,
        );
      }
      if (request.method == 'GET' && path == '/api/v1/club-auth/feed') {
        return http.Response(
          jsonEncode({
            'items': [
              {
                'id': 'p1',
                'authorUid': 'u2',
                'authorName': 'Pip',
                'text': 'secret ending',
                'blurred': true,
                'hidden': false,
                'replyTo': null,
                'toUid': null,
              },
            ],
          }),
          200,
        );
      }
      if (request.method == 'GET' && path == '/api/v1/club-auth/messages') {
        return http.Response(jsonEncode({'items': <Object?>[]}), 200);
      }
      if (request.method == 'GET' && path == '/api/v1/club-auth/reports') {
        return http.Response(
          jsonEncode({
            'items': [
              {
                'contentId': 'p1',
                'reason': 'spoiler',
                'text': 'reported text',
                'authorUid': 'u2',
                'authorName': 'Pip',
              },
            ],
          }),
          200,
        );
      }
      if (request.method == 'GET' && path == '/api/v1/club-auth/audit') {
        return http.Response(
          jsonEncode({
            'items': [
              {
                'actorUid': 'me',
                'action': 'hide',
                'target': 'p1',
                'at': '2026-01-01T00:00:00Z',
                'reason': null,
              },
            ],
          }),
          200,
        );
      }
      if (request.method == 'PUT' && path == '/api/v1/club-auth/space') {
        final body = jsonDecode(request.body);
        paused = (body as Map<String, dynamic>)['paused'] == true;
        return http.Response(jsonEncode({'ok': true}), 200);
      }
      if (request.method == 'POST' && path.contains('/api/v1/club-auth/content/p1/report')) {
        return http.Response(jsonEncode({'ok': true}), 200);
      }
      return http.Response('Not Found', 404);
    });
  }
}

Future<void> pump(WidgetTester tester, MockBackend backend, String role) async {
  tester.view.physicalSize = const Size(800, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: ClubSafetyPanel(
            client: ClubSafetyClient(baseUrl: 'https://x.test', httpClient: backend.client),
            call: <T>(Future<T> Function(String) f) => f('t'),
            me: ClubMemberView(uid: 'me', displayName: 'Sunny', role: role),
            members: const [
              ClubMemberView(uid: 'me', displayName: 'Sunny', role: 'member'),
              ClubMemberView(uid: 'u2', displayName: 'Pip', role: 'member'),
            ],
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('spoiler text hidden until tapping', (tester) async {
    final backend = MockBackend();
    await pump(tester, backend, 'member');

    expect(find.text('Spoiler hidden - tap to reveal'), findsOneWidget);
    expect(find.text('secret ending'), findsNothing);

    await tester.tap(find.text('Spoiler hidden - tap to reveal'));
    await tester.pumpAndSettle();
    expect(find.text('secret ending'), findsOneWidget);
  });

  testWidgets('member sees restricted view', (tester) async {
    final backend = MockBackend();
    await pump(tester, backend, 'member');

    expect(find.byKey(ClubSafetyKeys.pause), findsNothing);
    expect(find.text('Reported posts'), findsNothing);
    expect(find.text('Audit log'), findsNothing);
    expect(backend.calls.contains('GET /api/v1/club-auth/reports'), isFalse);
    expect(backend.calls.contains('GET /api/v1/club-auth/audit'), isFalse);
  });

  testWidgets('paused member sees banner and disabled send', (tester) async {
    final backend = MockBackend();
    backend.paused = true;
    await pump(tester, backend, 'member');

    expect(find.text('Space paused by organizer'), findsOneWidget);
    final sendBtn = find.byKey(ClubSafetyKeys.send);
    expect(tester.widget<FilledButton>(sendBtn).onPressed, isNull);
  });

  testWidgets('muted member sees banner', (tester) async {
    final backend = MockBackend();
    backend.muted = true;
    await pump(tester, backend, 'member');

    expect(find.text('You are muted right now. You can still read and report.'), findsOneWidget);
  });

  testWidgets('organizer toggles pause', (tester) async {
    final backend = MockBackend();
    await pump(tester, backend, 'organizer');

    await tester.tap(find.byKey(ClubSafetyKeys.pause));
    await tester.pumpAndSettle();

    expect(backend.calls.contains('PUT /api/v1/club-auth/space'), isTrue);
    expect(find.text('Space paused by organizer'), findsOneWidget);
    expect(find.text('Reported posts'), findsOneWidget);
    expect(find.text('Audit log'), findsOneWidget);
  });

  testWidgets('member reports content', (tester) async {
    final backend = MockBackend();
    await pump(tester, backend, 'member');

    await tester.tap(find.byKey(ClubSafetyKeys.menu('p1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Report: safety concern'));
    await tester.pumpAndSettle();

    expect(backend.calls.contains('POST /api/v1/club-auth/content/p1/report'), isTrue);
  });

  testWidgets('dm disabled message', (tester) async {
    final backend = MockBackend();
    backend.dmEnabled = false;
    await pump(tester, backend, 'member');

    expect(find.text('Direct messages are off for this club.'), findsOneWidget);
  });
}
