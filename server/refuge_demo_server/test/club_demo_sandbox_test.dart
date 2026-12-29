import 'dart:convert';

import 'package:refuge_demo_server/club_auth/club_auth_service.dart';
import 'package:refuge_demo_server/club_auth/club_store.dart';
import 'package:refuge_demo_server/club_auth/firebase_token_verifier.dart';
import 'package:refuge_demo_server/club_auth/memory_safety_store.dart';
import 'package:test/test.dart';

final class _FakeVerifier implements TokenVerifier {
  _FakeVerifier(this.users);

  final Map<String, VerifiedUser> users;

  @override
  Future<VerifiedUser?> verify(String token) async => users[token];
}

void main() {
  late InMemorySafetyStore safety;
  late InMemoryClubStore store;
  late ClubAuthService auth;
  var now = DateTime.utc(2026, 12, 28, 12);

  Future<ClubReply> call(String method, String path, String? token, [Map<String, Object?>? body]) =>
      auth.handle(
        method: method,
        path: path,
        authorization: token != null ? 'Bearer $token' : null,
        body: body != null ? jsonEncode(body) : '',
      );

  setUp(() {
    now = DateTime.utc(2026, 12, 28, 12);
    safety = InMemorySafetyStore();
    store = InMemoryClubStore(onAudit: safety.record);
    final verifier = _FakeVerifier({
      'visitor1': const VerifiedUser(uid: 'v1', email: 'v1@example.com', emailVerified: true),
      'visitor2': const VerifiedUser(uid: 'v2', email: 'v2@example.com', emailVerified: true),
    });
    auth = ClubAuthService(
      verifier: verifier,
      store: store,
      safety: safety,
      bootstrapOrganizerEmail: 'configured-org@example.com',
      demoSelfServeBootstrap: true,
      demoResetNotice: 'Resets nightly at midnight UTC.',
      clock: () => now,
    );
  });

  group('club_demo_sandbox.feature', () {
    test('sandbox metadata is exposed only when self-serve is enabled', () async {
      final reply = await call('GET', 'sandbox', null);
      expect(reply.status, 200);
      expect(reply.body['selfServeBootstrap'], isTrue);
      expect(reply.body['resetNotice'], 'Resets nightly at midnight UTC.');
    });

    test('first verified visitor becomes Organizer; second needs an invite', () async {
      final first = await call('GET', 'me', 'visitor1');
      expect(first.status, 200);
      expect(first.body['role'], 'organizer');

      final second = await call('GET', 'me', 'visitor2');
      expect(second.status, 403);
      expect(second.body['error'], 'not_member');
    });

    test('concurrent first sign-ins promote exactly one Organizer', () async {
      final replies = await Future.wait([
        call('GET', 'me', 'visitor1'),
        call('GET', 'me', 'visitor2'),
      ]);
      final codes = replies.map((r) => r.status).toList()..sort();
      expect(codes, [200, 403]);
    });

    test('invalid invite is refused and valid invite joins as Member', () async {
      await call('GET', 'me', 'visitor1');

      final badJoin = await call('POST', 'join', 'visitor2', {
        'code': 'WRONG123',
        'displayName': 'Visitor Two',
        'acceptedRules': true,
      });
      expect(badJoin.status, 403);
      expect(badJoin.body['error'], 'invalid_invite');

      final invite = await call('POST', 'invites', 'visitor1', {'maxUses': 1});
      expect(invite.status, 201);
      final code = invite.body['code']! as String;

      final goodJoin = await call('POST', 'join', 'visitor2', {
        'code': code,
        'displayName': 'Visitor Two',
        'acceptedRules': true,
      });
      expect(goodJoin.status, 200);
      expect(goodJoin.body['role'], 'member');
    });

    test('post creation, feed read, and content reporting work end-to-end', () async {
      await call('GET', 'me', 'visitor1');
      final post = await call('POST', 'posts', 'visitor1', {'text': 'Hello club'});
      expect(post.status, 201);
      final postId = post.body['id']! as String;

      final feed = await call('GET', 'feed', 'visitor1');
      expect(feed.status, 200);
      expect(feed.body['items'], hasLength(1));

      final report = await call('POST', 'content/$postId/report', 'visitor1', {
        'reason': 'spoiler',
      });
      expect(report.status, 200);
    });
  });
}
