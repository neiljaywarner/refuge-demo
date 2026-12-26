import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:refuge_core/refuge_core.dart';
import 'package:test/test.dart';

void main() {
  const baseUrl = 'https://x.test';
  const token = 't';
  const authHeader = 'Bearer $token';

  group('ClubSafetyClient', () {
    test('all public methods succeed with correct requests', () async {
      final client = ClubSafetyClient(
        baseUrl: baseUrl,
        httpClient: MockClient((request) async {
          final path = request.url.path;
          final method = request.method;
          final auth = request.headers['Authorization'];

          // Validate Authorization header
          expect(auth, equals(authHeader));

          // Validate paths and methods
          if (path == '/api/v1/club-auth/space' && method == 'GET') {
            return http.Response(
              jsonEncode({'paused': false, 'dmEnabled': true, 'dmOptIn': true, 'muted': false}),
              200,
            );
          }
          if (path == '/api/v1/club-auth/feed' && method == 'GET') {
            return http.Response(
              jsonEncode({
                'items': [
                  {
                    'id': '1',
                    'authorUid': 'u1',
                    'authorName': 'n1',
                    'text': 'h',
                    'blurred': false,
                    'hidden': false,
                  },
                ],
              }),
              200,
            );
          }
          if (path == '/api/v1/club-auth/messages' && method == 'GET') {
            return http.Response(
              jsonEncode({
                'items': [
                  {
                    'id': '2',
                    'authorUid': 'u2',
                    'authorName': 'n2',
                    'text': 'm',
                    'blurred': false,
                    'hidden': false,
                  },
                ],
              }),
              200,
            );
          }
          if (path == '/api/v1/club-auth/posts' && method == 'POST') {
            expect(request.body, contains('"text":"hello"'));
            return http.Response('{}', 200);
          }
          if (path == '/api/v1/club-auth/messages' && method == 'POST') {
            expect(request.body, contains('"toUid":"u3"'));
            return http.Response('{}', 200);
          }
          if (path == '/api/v1/club-auth/content/c1/report' && method == 'POST') {
            expect(request.body, contains('"reason":"bad"'));
            return http.Response('{}', 200);
          }
          if (path == '/api/v1/club-auth/content/c1/act' && method == 'POST') {
            return http.Response('{}', 200);
          }
          if (path == '/api/v1/club-auth/reports' && method == 'GET') {
            return http.Response(
              jsonEncode({
                'items': [
                  {
                    'contentId': 'c1',
                    'reason': 'r',
                    'text': 't',
                    'authorUid': 'u',
                    'authorName': 'n',
                  },
                ],
              }),
              200,
            );
          }
          if (path == '/api/v1/club-auth/members/u1/mute' && method == 'PUT') {
            expect(request.body, contains('"hours":5'));
            return http.Response('{}', 200);
          }
          if (path == '/api/v1/club-auth/members/u1/mute' && method == 'DELETE') {
            return http.Response('{}', 200);
          }
          if (path == '/api/v1/club-auth/space' && method == 'PUT') {
            expect(request.body, contains('"paused":true'));
            return http.Response('{}', 200);
          }
          if (path == '/api/v1/club-auth/settings' && method == 'PUT') {
            expect(request.body, contains('"dmEnabled":true'));
            return http.Response('{}', 200);
          }
          if (path == '/api/v1/club-auth/me/dm' && method == 'PUT') {
            expect(request.body, contains('"allow":true'));
            return http.Response('{}', 200);
          }
          if (path == '/api/v1/club-auth/audit' && method == 'GET') {
            return http.Response(
              jsonEncode({
                'items': [
                  {'actorUid': 'a', 'action': 'x', 'target': 't', 'at': 'now'},
                ],
              }),
              200,
            );
          }
          throw Exception('Unexpected request: $method $path');
        }),
      );

      final c = client;
      expect(await c.space(token), isA<ClubSpace>());
      expect(await c.feed(token), isA<List<ClubPost>>());
      expect(await c.messages(token), isA<List<ClubPost>>());
      await c.createPost(token, 'hello');
      await c.sendMessage(token, toUid: 'u3', text: 'hi');
      await c.report(token, 'c1', 'bad');
      await c.moderate(token, 'c1', 'act');
      expect(await c.reports(token), isA<List<ClubReport>>());
      await c.mute(token, 'u1', hours: 5);
      await c.unmute(token, 'u1');
      await c.setPaused(token, true);
      await c.setDmEnabled(token, true);
      await c.setDmOptIn(token, true);
      expect(await c.audit(token), isA<List<ClubAuditLine>>());
    });

    test('handles 403 muted error', () async {
      final client = ClubSafetyClient(
        baseUrl: baseUrl,
        httpClient: MockClient((r) async => http.Response('{"error":"muted"}', 403)),
      );
      await expectLater(
        client.space(token),
        throwsA(isA<ClubAuthException>().having((e) => e.code, 'code', 'muted')),
      );
    });

    test('handles non-JSON body as network error', () async {
      final client = ClubSafetyClient(
        baseUrl: baseUrl,
        httpClient: MockClient((r) async => http.Response('not json', 400)),
      );
      await expectLater(
        client.feed(token),
        throwsA(isA<ClubAuthException>().having((e) => e.code, 'code', 'network')),
      );
    });

    test('handles throwing client as network error', () async {
      final client = ClubSafetyClient(
        baseUrl: baseUrl,
        httpClient: MockClient((r) async => throw Exception('crash')),
      );
      await expectLater(
        client.messages(token),
        throwsA(isA<ClubAuthException>().having((e) => e.code, 'code', 'network')),
      );
    });
  });
}
