import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:refuge_core/refuge_core.dart';
import 'package:test/test.dart';

void main() {
  const baseUrl = 'https://x.test';
  const apiKey = 'test-api-key';
  const token = 't';

  group('FirebaseAuthRestClient', () {
    test('signUp success', () async {
      final client = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.toString(), contains('accounts:signUp?key=$apiKey'));
        final body = jsonDecode(request.body);
        expect(body['email'], 'u@e.com');
        return http.Response(
          jsonEncode({'idToken': 'id', 'refreshToken': 'ref', 'email': 'u@e.com'}),
          200,
        );
      });

      final auth = FirebaseAuthRestClient(apiKey: apiKey, httpClient: client);
      final session = await auth.signUp('u@e.com', 'pass');

      expect(session.idToken, 'id');
      expect(session.refreshToken, 'ref');
      expect(session.email, 'u@e.com');
    });

    test('signIn success', () async {
      final client = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.toString(), contains('accounts:signInWithPassword'));
        return http.Response(
          jsonEncode({'idToken': 'id', 'refreshToken': 'ref', 'email': 'u@e.com'}),
          200,
        );
      });

      final auth = FirebaseAuthRestClient(apiKey: apiKey, httpClient: client);
      final session = await auth.signIn('u@e.com', 'pass');

      expect(session.idToken, 'id');
    });

    test('refresh success', () async {
      final client = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.toString(), contains('securetoken.googleapis.com'));
        expect(request.bodyFields['grant_type'], 'refresh_token');
        expect(request.bodyFields['refresh_token'], 'old-ref');
        return http.Response(jsonEncode({'id_token': 'new-id', 'refresh_token': 'new-ref'}), 200);
      });

      final auth = FirebaseAuthRestClient(apiKey: apiKey, httpClient: client);
      final session = await auth.refresh(
        const ClubSession(idToken: 'old-id', refreshToken: 'old-ref', email: 'e'),
      );

      expect(session.idToken, 'new-id');
      expect(session.refreshToken, 'new-ref');
    });

    test('sendVerificationEmail success', () async {
      final client = MockClient((request) async {
        expect(request.method, 'POST');
        return http.Response('{}', 200);
      });
      final auth = FirebaseAuthRestClient(apiKey: apiKey, httpClient: client);
      await auth.sendVerificationEmail('token');
    });

    test('sendPasswordReset success', () async {
      final client = MockClient((request) async {
        expect(request.method, 'POST');
        return http.Response('{}', 200);
      });
      final auth = FirebaseAuthRestClient(apiKey: apiKey, httpClient: client);
      await auth.sendPasswordReset('e@e.com');
    });

    test('error WEAK_PASSWORD', () async {
      final client = MockClient(
        (request) async => http.Response('{"error":{"message":"WEAK_PASSWORD : too short"}}', 400),
      );
      final auth = FirebaseAuthRestClient(apiKey: apiKey, httpClient: client);
      await expectLater(
        auth.signIn('e', 'p'),
        throwsA(isA<ClubAuthException>().having((e) => e.code, 'code', 'WEAK_PASSWORD')),
      );
    });

    test('error forbidden', () async {
      final client = MockClient((request) async => http.Response('{"error":"forbidden"}', 403));
      final api = ClubMembershipClient(baseUrl: 'https://x.test', httpClient: client);
      await expectLater(
        api.me('t'),
        throwsA(isA<ClubAuthException>().having((e) => e.code, 'code', 'forbidden')),
      );
    });

    test('error non-JSON', () async {
      final client = MockClient((request) async => http.Response('not json', 400));
      final auth = FirebaseAuthRestClient(apiKey: apiKey, httpClient: client);
      await expectLater(
        auth.signIn('e', 'p'),
        throwsA(isA<ClubAuthException>().having((e) => e.code, 'code', 'network')),
      );
    });

    test('error throwing client', () async {
      final client = MockClient((request) async => throw Exception('fail'));
      final auth = FirebaseAuthRestClient(apiKey: apiKey, httpClient: client);
      await expectLater(
        auth.signIn('e', 'p'),
        throwsA(isA<ClubAuthException>().having((e) => e.code, 'code', 'network')),
      );
    });
  });

  group('ClubMembershipClient', () {
    test('me success', () async {
      final client = MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.toString(), '$baseUrl/api/v1/club-auth/me');
        expect(request.headers['Authorization'], 'Bearer $token');
        return http.Response(jsonEncode({'uid': '1', 'displayName': 'N', 'role': 'A'}), 200);
      });
      final club = ClubMembershipClient(baseUrl: baseUrl, httpClient: client);
      final view = await club.me(token);
      expect(view.uid, '1');
    });

    test('join success', () async {
      final client = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.toString(), '$baseUrl/api/v1/club-auth/join');
        expect(request.headers['Authorization'], 'Bearer $token');
        final body = jsonDecode(request.body);
        expect(body['code'], 'abc');
        return http.Response(jsonEncode({'uid': '1', 'displayName': 'N', 'role': 'A'}), 200);
      });
      final club = ClubMembershipClient(baseUrl: baseUrl, httpClient: client);
      final view = await club.join(token, code: 'abc', displayName: 'N', acceptedRules: true);
      expect(view.uid, '1');
    });

    test('sandbox success does not send a token', () async {
      final client = MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.toString(), '$baseUrl/api/v1/club-auth/sandbox');
        expect(request.headers['Authorization'], isNull);
        return http.Response(
          jsonEncode({
            'selfServeBootstrap': true,
            'resetNotice': 'Demo data resets daily at 03:15 UTC.',
          }),
          200,
        );
      });
      final club = ClubMembershipClient(baseUrl: baseUrl, httpClient: client);
      final notice = await club.sandbox();
      expect(notice.selfServeBootstrap, isTrue);
      expect(notice.resetNotice, 'Demo data resets daily at 03:15 UTC.');
    });

    test('sandbox hides the notice when the flag is off or the call fails', () async {
      final off = MockClient(
        (request) async => http.Response(
          jsonEncode({'selfServeBootstrap': false, 'resetNotice': 'should stay hidden'}),
          200,
        ),
      );
      final hidden = await ClubMembershipClient(baseUrl: baseUrl, httpClient: off).sandbox();
      expect(hidden.selfServeBootstrap, isFalse);
      expect(hidden.resetNotice, isEmpty);

      final failing = MockClient((request) async => http.Response('nope', 503));
      final failed = await ClubMembershipClient(baseUrl: baseUrl, httpClient: failing).sandbox();
      expect(failed.selfServeBootstrap, isFalse);
      expect(failed.resetNotice, isEmpty);
    });

    test('members success', () async {
      final client = MockClient((request) async {
        expect(request.method, 'GET');
        return http.Response(
          jsonEncode({
            'items': [
              {'uid': '1', 'displayName': 'N', 'role': 'A'},
            ],
          }),
          200,
        );
      });
      final club = ClubMembershipClient(baseUrl: baseUrl, httpClient: client);
      final list = await club.members(token);
      expect(list.length, 1);
    });

    test('invites success', () async {
      final client = MockClient((request) async {
        expect(request.method, 'GET');
        return http.Response(
          jsonEncode({
            'items': [
              {'id': 'i', 'maxUses': 1, 'usesCount': 0, 'revoked': false},
            ],
          }),
          200,
        );
      });
      final club = ClubMembershipClient(baseUrl: baseUrl, httpClient: client);
      final list = await club.invites(token);
      expect(list.first.id, 'i');
    });

    test('createInvite success', () async {
      final client = MockClient((request) async {
        expect(request.method, 'POST');
        return http.Response(jsonEncode({'code': 'new-code'}), 200);
      });
      final club = ClubMembershipClient(baseUrl: baseUrl, httpClient: client);
      final code = await club.createInvite(token, maxUses: 5);
      expect(code, 'new-code');
    });

    test('revokeInvite success', () async {
      final client = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.toString(), '$baseUrl/api/v1/club-auth/invites/id/revoke');
        return http.Response('{}', 200);
      });
      final club = ClubMembershipClient(baseUrl: baseUrl, httpClient: client);
      await club.revokeInvite(token, 'id');
    });

    test('setRole success', () async {
      final client = MockClient((request) async {
        expect(request.method, 'PUT');
        expect(request.url.toString(), '$baseUrl/api/v1/club-auth/members/u/role');
        final body = jsonDecode(request.body);
        expect(body['role'], 'admin');
        return http.Response('{}', 200);
      });
      final club = ClubMembershipClient(baseUrl: baseUrl, httpClient: client);
      await club.setRole(token, 'u', 'admin');
    });

    test('removeMember success', () async {
      final client = MockClient((request) async {
        expect(request.method, 'DELETE');
        expect(request.url.toString(), '$baseUrl/api/v1/club-auth/members/u');
        return http.Response('{}', 200);
      });
      final club = ClubMembershipClient(baseUrl: baseUrl, httpClient: client);
      await club.removeMember(token, 'u');
    });
  });
}
