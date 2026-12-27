import 'dart:convert';

import 'package:refuge_demo_server/club_auth/club_auth_service.dart';
import 'package:refuge_demo_server/club_auth/club_store.dart';
import 'package:refuge_demo_server/club_auth/firebase_token_verifier.dart';
import 'package:refuge_demo_server/club_auth/memory_safety_store.dart';
import 'package:test/test.dart';

/// A fake implementation of [TokenVerifier] for testing purposes.
final class FakeVerifier implements TokenVerifier {
  /// Creates a [FakeVerifier] with the provided user map.
  FakeVerifier(this.users);

  @override
  Future<VerifiedUser?> verify(String token) async => users[token];

  /// The map of tokens to verified users.
  final Map<String, VerifiedUser> users;
}

void main() {
  late InMemoryClubStore store;
  late ClubAuthService service;
  late FakeVerifier verifier;
  late DateTime now;

  /// Helper to create a verified user.
  VerifiedUser createUser(String uid, String email, {bool verified = true}) =>
      VerifiedUser(uid: uid, email: email, emailVerified: verified);

  setUp(() {
    now = DateTime.utc(2026, 1, 1);
    final safety = InMemorySafetyStore();
    store = InMemoryClubStore(onAudit: safety.record);
    final users = {
      'org': createUser('org', 'org@example.com'),
      'mod': createUser('mod', 'mod@example.com'),
      'mem': createUser('mem', 'mem@example.com'),
      'mem2': createUser('mem2', 'mem2@example.com'),
      'unverified': createUser('unv', 'unv@example.com', verified: false),
    };
    verifier = FakeVerifier(users);
    service = ClubAuthService(
      verifier: verifier,
      store: store,
      safety: safety,
      bootstrapOrganizerEmail: 'ORG@example.com',
      clock: () => now,
    );
  });

  /// Helper to call the service with a specific method, path, and user.
  Future<ClubReply> call(
    String method,
    String path,
    String? user, [
    Map<String, Object?>? body,
  ]) async {
    final auth = user != null ? 'Bearer $user' : null;
    final bodyStr = jsonEncode(body ?? {});
    return await service.handle(method: method, path: path, authorization: auth, body: bodyStr);
  }

  /// Helper to invite a user to the club.
  Future<String> invite({int maxUses = 1}) async {
    final reply = await call('POST', 'invites', 'org', {'maxUses': maxUses, 'expiresInDays': 7});
    expect(reply.status, equals(201));
    return reply.body['code'] as String;
  }

  /// Helper to join the club using a code.
  Future<ClubReply> join(String user, String code) async =>
      await call('POST', 'join', user, {'code': code, 'displayName': user, 'acceptedRules': true});

  group('ClubAuthService Tests', () {
    test('unauthenticated and unknown tokens return 401', () async {
      final paths = ['feed', 'events', 'members', 'me'];
      for (final path in paths) {
        final r1 = await call('GET', path, null);
        expect(r1.status, equals(401));
        expect(r1.body['error'], equals('unauthenticated'));

        final r2 = await call('GET', path, 'unknown');
        expect(r2.status, equals(401));
        expect(r2.body['error'], equals('unauthenticated'));
      }
    });

    test('unverified email returns 403', () async {
      final reply = await call('GET', 'feed', 'unverified');
      expect(reply.status, equals(403));
      expect(reply.body['error'], equals('email_not_verified'));
    });

    test('uninvited verified user returns 403', () async {
      for (final path in ['feed', 'events', 'members']) {
        final reply = await call('GET', path, 'mem');
        expect(reply.status, equals(403));
        expect(reply.body['error'], equals('not_member'));
      }
    });

    test('valid code joins with role member and allows access', () async {
      final code = await invite();
      final joinReply = await join('mem', code);
      expect(joinReply.status, equals(200));

      final feedReply = await call('GET', 'feed', 'mem');
      expect(feedReply.status, equals(200));
    });

    test('invalid or expired/revoked codes return 403', () async {
      // Wrong code
      final wrong = await join('mem', 'WRONGCODE');
      expect(wrong.status, equals(403));
      expect(wrong.body['error'], equals('invalid_invite'));

      // Revoked code
      final code = await invite();
      final inviteId = (await service.store.invites()).first.id;
      await call('POST', 'invites/$inviteId/revoke', 'org');
      final revoked = await join('mem', code);
      expect(revoked.status, equals(403));
      expect(revoked.body['error'], equals('invalid_invite'));

      // Expired code
      final expCode = await invite();
      now = now.add(const Duration(days: 8));
      final expired = await join('mem', expCode);
      expect(expired.status, equals(403));

      // Used-up single-use code
      now = DateTime.utc(2026, 1, 1);
      final singleCode = await invite(maxUses: 1);
      await join('mem', singleCode);
      final usedUp = await join('mem2', singleCode);
      expect(usedUp.status, equals(403));
    });

    test('members and moderators get 403 on every organizer route', () async {
      await call('GET', 'me', 'org');
      final code = await invite(maxUses: 2);
      expect((await join('mod', code)).status, 200);
      expect((await join('mem', code)).status, 200);
      await call('PUT', 'members/mod/role', 'org', {'role': 'moderator'});

      const organizerRoutes = [
        ('GET', 'invites'),
        ('POST', 'invites'),
        ('POST', 'invites/x/revoke'),
        ('PUT', 'members/org/role'),
        ('DELETE', 'members/org'),
      ];
      for (final user in ['mem', 'mod']) {
        for (final (method, path) in organizerRoutes) {
          final reply = await call(method, path, user, {'role': 'member'});
          expect(reply.status, 403, reason: '$user $method $path');
          expect(reply.body['error'], 'forbidden');
        }
      }
      expect((await store.member('org'))?.role, ClubRole.organizer);
    });

    test('nobody becomes organizer without the bootstrap email', () async {
      final reply = await call('GET', 'me', 'mem');
      expect(reply.status, 403);
      expect(await store.members(), isEmpty);
    });

    test('sandbox metadata stays hidden unless self-serve is enabled', () async {
      final hidden = await service.handle(method: 'GET', path: 'sandbox');
      expect(hidden.status, 200);
      expect(hidden.body['selfServeBootstrap'], isFalse);
      expect(hidden.body['resetNotice'], isEmpty);

      final method = await service.handle(method: 'POST', path: 'sandbox');
      expect(method.status, 405);
    });

    test('self-serve flag is off unless the env value is exactly true', () {
      expect(clubDemoSelfServeEnabled(null), isFalse);
      expect(clubDemoSelfServeEnabled(''), isFalse);
      expect(clubDemoSelfServeEnabled('TRUE'), isFalse);
      expect(clubDemoSelfServeEnabled('1'), isFalse);
      expect(clubDemoSelfServeEnabled('true'), isTrue);
      expect(clubDemoSelfServeEnabled(' true '), isFalse);
    });

    test('organizer cannot demote or delete self if last', () async {
      await call('GET', 'feed', 'org');

      final demote = await call('PUT', 'members/org/role', 'org', {'role': 'member'});
      expect(demote.status, equals(409));
      expect(demote.body['error'], equals('last_organizer'));

      final remove = await call('DELETE', 'members/org', 'org');
      expect(remove.status, equals(409));
      expect(remove.body['error'], equals('last_organizer'));
    });

    test('removed member gets 403', () async {
      final code = await invite();
      await join('mem', code);
      await call('DELETE', 'members/mem', 'org');
      final r = await call('GET', 'feed', 'mem');
      expect(r.status, equals(403));
      expect(r.body['error'], equals('not_member'));
    });

    test('lists do not leak sensitive info', () async {
      final code = await invite();
      await join('mem', code);
      final mList = await call('GET', 'members', 'org');
      final iList = await call('GET', 'invites', 'org');

      final mStr = jsonEncode(mList.body);
      final iStr = jsonEncode(iList.body);

      expect(mStr.contains('@example.com'), isFalse);
      expect(mStr.contains('codeHash'), isFalse);
      expect(mStr.contains(code), isFalse);
      expect(iStr.contains('@example.com'), isFalse);
      expect(iStr.contains('codeHash'), isFalse);
      expect(iStr.contains(code), isFalse);
    });

    test('validation errors', () async {
      final code = await invite();
      await join('mem', code);

      // Rules not accepted
      final r1 = await call('POST', 'join', 'mem', {
        'code': code,
        'displayName': 'User',
        'acceptedRules': false,
      });
      expect(r1.status, equals(400));
      expect(r1.body['error'], equals('rules_not_accepted'));

      // Invalid name
      final r2 = await call('POST', 'join', 'mem', {
        'code': code,
        'displayName': 'User@Name',
        'acceptedRules': true,
      });
      expect(r2.status, equals(400));
      expect(r2.body['error'], equals('invalid_name'));
    });

    test(
      'self-serve first verified email becomes organizer; the next user needs an invite',
      () async {
        final safety = InMemorySafetyStore();
        final sandboxStore = InMemoryClubStore(onAudit: safety.record);
        final sandbox = ClubAuthService(
          verifier: verifier,
          store: sandboxStore,
          safety: safety,
          demoSelfServeBootstrap: true,
          demoResetNotice: 'Demo data resets daily at 03:15 UTC.',
          clock: () => now,
        );

        Future<ClubReply> sandboxCall(String method, String path, String? user) async {
          final auth = user != null ? 'Bearer $user' : null;
          return sandbox.handle(method: method, path: path, authorization: auth, body: '{}');
        }

        final meta = await sandboxCall('GET', 'sandbox', null);
        expect(meta.status, 200);
        expect(meta.body['selfServeBootstrap'], isTrue);
        expect(meta.body['resetNotice'], 'Demo data resets daily at 03:15 UTC.');

        final first = await sandboxCall('GET', 'me', 'mem');
        expect(first.status, 200);
        expect(first.body['role'], 'organizer');
        expect((await sandboxStore.member('mem'))?.role, ClubRole.organizer);

        final second = await sandboxCall('GET', 'me', 'mem2');
        expect(second.status, 403);
        expect(second.body['error'], 'not_member');
        expect(await sandboxStore.member('mem2'), isNull);

        final join = await sandbox.handle(
          method: 'POST',
          path: 'join',
          authorization: 'Bearer mem2',
          body: jsonEncode({'code': 'NOPE', 'displayName': 'mem2', 'acceptedRules': true}),
        );
        expect(join.status, 403);
        expect(join.body['error'], 'invalid_invite');
      },
    );

    test('self-serve concurrent first sign-ins promote only one organizer', () async {
      final safety = InMemorySafetyStore();
      final sandboxStore = InMemoryClubStore(onAudit: safety.record);
      final sandbox = ClubAuthService(
        verifier: verifier,
        store: sandboxStore,
        safety: safety,
        demoSelfServeBootstrap: true,
        clock: () => now,
      );

      final replies = await Future.wait([
        sandbox.handle(method: 'GET', path: 'me', authorization: 'Bearer mem'),
        sandbox.handle(method: 'GET', path: 'me', authorization: 'Bearer mem2'),
      ]);
      final organizers = replies.where((reply) => reply.status == 200).toList();
      final blocked = replies.where((reply) => reply.status == 403).toList();
      expect(organizers, hasLength(1));
      expect(organizers.single.body['role'], 'organizer');
      expect(blocked, hasLength(1));
      expect(blocked.single.body['error'], 'not_member');
      expect(await sandboxStore.members(), hasLength(1));
    });

    test('routing errors', () async {
      await call('GET', 'me', 'org');
      final code = await invite();
      await join('mem', code);

      final r404 = await call('GET', 'unknown', 'org');
      expect(r404.status, equals(404));

      final r405 = await call('DELETE', 'feed', 'mem');
      expect(r405.status, equals(405));
    });
  });
}
