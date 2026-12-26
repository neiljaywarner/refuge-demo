import 'dart:convert';

import 'package:refuge_demo_server/club_auth/club_auth_service.dart';
import 'package:refuge_demo_server/club_auth/club_store.dart';
import 'package:refuge_demo_server/club_auth/firebase_token_verifier.dart';
import 'package:refuge_demo_server/club_auth/memory_safety_store.dart';
import 'package:test/test.dart';

final class FakeVerifier implements TokenVerifier {
  FakeVerifier(this.users);

  @override
  Future<VerifiedUser?> verify(String token) async => users[token];

  final Map<String, VerifiedUser> users;
}

List<Map<String, Object?>> items(ClubReply reply) => (reply.body['items']! as List<Object?>).cast();

void main() {
  late InMemoryClubStore store;
  late ClubAuthService authService;
  late FakeVerifier verifier;
  late InMemorySafetyStore safety;
  late DateTime now;

  VerifiedUser createUser(String uid, String email, {bool verified = true}) =>
      VerifiedUser(uid: uid, email: email, emailVerified: verified);

  setUp(() {
    now = DateTime.utc(2026, 1, 1);
    safety = InMemorySafetyStore();
    store = InMemoryClubStore(onAudit: safety.record);
    final users = {
      'org': createUser('org', 'org@example.com'),
      'mod': createUser('mod', 'mod@example.com'),
      'mem': createUser('mem', 'mem@example.com'),
      'mem2': createUser('mem2', 'mem2@example.com'),
      'unverified': createUser('unv', 'unv@example.com', verified: false),
    };
    verifier = FakeVerifier(users);
    authService = ClubAuthService(
      verifier: verifier,
      store: store,
      safety: safety,
      bootstrapOrganizerEmail: 'ORG@example.com',
      clock: () => now,
    );
  });

  Future<ClubReply> call(
    String method,
    String path,
    String? user, [
    Map<String, Object?>? body,
  ]) async {
    final auth = user != null ? 'Bearer $user' : null;
    final bodyStr = jsonEncode(body ?? {});
    return await authService.handle(method: method, path: path, authorization: auth, body: bodyStr);
  }

  Future<String> invite({int maxUses = 1}) async {
    final reply = await call('POST', 'invites', 'org', {'maxUses': maxUses, 'expiresInDays': 7});
    expect(reply.status, equals(201));
    return reply.body['code'] as String;
  }

  Future<ClubReply> join(String user, String code) async =>
      await call('POST', 'join', user, {'code': code, 'displayName': user, 'acceptedRules': true});

  group('ClubSafetyService Tests', () {
    setUp(() async {
      await call('GET', 'me', 'org');
      final code = await invite(maxUses: 3);
      await join('mod', code);
      await join('mem', code);
      await join('mem2', code);
      await call('PUT', 'members/mod/role', 'org', {'role': 'moderator'});
    });

    test('DMs: default refused, one-sided refused, both allowed, third party cannot see', () async {
      // Default refused
      var r = await call('POST', 'messages', 'mem', {'toUid': 'mem2', 'text': 'hi'});
      expect(r.status, 403);
      expect(r.body['error'], 'dm_disabled');

      // Enable DMs for organizer
      await call('PUT', 'settings', 'org', {'dmEnabled': true});

      // One side opted in
      await call('PUT', 'me/dm', 'mem', {'allow': true});
      r = await call('POST', 'messages', 'mem', {'toUid': 'mem2', 'text': 'hi'});
      expect(r.status, 403);
      expect(r.body['error'], 'dm_not_allowed');

      // Both opted in
      await call('PUT', 'me/dm', 'mem2', {'allow': true});
      r = await call('POST', 'messages', 'mem', {'toUid': 'mem2', 'text': 'hello'});
      expect(r.status, 201);

      // Third party cannot see
      final feed = await call('GET', 'feed', 'mod');
      expect(items(feed).any((i) => i['text'] == 'hello'), isFalse);
    });

    test('Paused space: member cannot post, moderator can, resume works', () async {
      await call('PUT', 'space', 'mod', {'paused': true});
      final space = await call('GET', 'space', 'mem');
      expect(space.body['paused'], isTrue);

      // Member post
      var r = await call('POST', 'posts', 'mem', {'text': 'hey'});
      expect(r.status, 403);
      expect(r.body['error'], 'space_paused');

      // Moderator post
      r = await call('POST', 'posts', 'mod', {'text': 'mod post'});
      expect(r.status, 201);

      // Resume
      await call('PUT', 'space', 'org', {'paused': false});
      r = await call('POST', 'posts', 'mem', {'text': 'back'});
      expect(r.status, 201);
    });

    test('Muting: 1h ends, indefinite stays', () async {
      // 1h mute
      await call('PUT', 'members/mem/mute', 'mod', {'hours': 1});
      var r = await call('POST', 'posts', 'mem', {'text': 'fail'});
      expect(r.status, 403);
      expect(r.body['error'], 'muted');

      now = now.add(const Duration(hours: 2));
      r = await call('POST', 'posts', 'mem', {'text': 'success'});
      expect(r.status, 201);

      // Indefinite
      await call('PUT', 'members/mem2/mute', 'mod', {});
      r = await call('POST', 'posts', 'mem2', {'text': 'fail2'});
      expect(r.status, 403);

      now = now.add(const Duration(days: 30));
      r = await call('POST', 'posts', 'mem2', {'text': 'fail3'});
      expect(r.status, 403);

      await call('DELETE', 'members/mem2/mute', 'mod');
      r = await call('POST', 'posts', 'mem2', {'text': 'finally'});
      expect(r.status, 201);
    });

    test('Mute permissions: moderator cannot mute org/mod, member cannot mute', () async {
      // Member cannot mute
      var r = await call('PUT', 'members/mod/mute', 'mem', {'hours': 1});
      expect(r.status, 403);

      // Mod cannot mute mod
      r = await call('PUT', 'members/mod/mute', 'mod', {'hours': 1});
      expect(r.status, 403);

      // Mod cannot mute org
      r = await call('PUT', 'members/org/mute', 'mod', {'hours': 1});
      expect(r.status, 403);
    });

    test('Reports and moderation: hide, blur, queue', () async {
      final post = await call('POST', 'posts', 'mem', {'text': 'bad'});
      final postId = post.body['id'];

      // Report
      final rep = await call('POST', 'content/$postId/report', 'mem', {'reason': 'unkind'});
      expect(rep.status, 200);

      // Check queue
      final reports = await call('GET', 'reports', 'mod');
      expect(items(reports).length, 1);

      // Hide
      await call('POST', 'content/$postId/hide', 'mod');
      final feed = await call('GET', 'feed', 'mem');
      expect(items(feed).any((i) => i['id'] == postId), isFalse);
      final reportsAfter = await call('GET', 'reports', 'mod');
      expect(items(reportsAfter).length, 0);

      // Blur
      final post2 = await call('POST', 'posts', 'mem', {'text': 'blurme'});
      final id2 = post2.body['id'];
      await call('POST', 'content/$id2/blur', 'mod');
      final feed2 = await call('GET', 'feed', 'mem');
      expect(items(feed2).firstWhere((i) => i['id'] == id2)['blurred'], isTrue);
    });

    test('Permissions: member vs moderator restrictions', () async {
      for (final (method, path) in const [
        ('GET', 'reports'),
        ('POST', 'content/123/hide'),
        ('PUT', 'space'),
        ('PUT', 'settings'),
        ('PUT', 'members/mem2/mute'),
        ('GET', 'audit'),
      ]) {
        final r = await call(method, path, 'mem', {'paused': true});
        expect(r.status, 403, reason: 'Member access to $method $path');
      }

      // Moderator restrictions
      expect((await call('GET', 'audit', 'mod')).status, 403);
      expect((await call('PUT', 'settings', 'mod', {'dmEnabled': true})).status, 403);
    });

    test('Moderator DM moderation: report then hide', () async {
      await call('PUT', 'settings', 'org', {'dmEnabled': true});
      await call('PUT', 'me/dm', 'mem', {'allow': true});
      await call('PUT', 'me/dm', 'mem2', {'allow': true});
      final msg = await call('POST', 'messages', 'mem', {'toUid': 'mem2', 'text': 'secret'});
      final msgId = msg.body['id'];

      // An outsider cannot report it, and nobody can hide it while unreported.
      expect(
        (await call('POST', 'content/$msgId/report', 'mod', {'reason': 'safety'})).status,
        404,
      );
      // Cannot hide unreported DM
      expect((await call('POST', 'content/$msgId/hide', 'mod')).status, 404);

      // Participant reports it
      await call('POST', 'content/$msgId/report', 'mem2', {'reason': 'safety'});

      // Now can hide
      expect((await call('POST', 'content/$msgId/hide', 'mod')).status, 200);
    });

    test('Audit logs', () async {
      final code = await invite();
      await join('mem2', code);
      await call('POST', 'invites', 'org');
      final post = await call('POST', 'posts', 'mem', {'text': 'p'});
      final postId = post.body['id'];
      await call('POST', 'content/$postId/report', 'mem', {'reason': 'safety'});
      await call('POST', 'content/$postId/hide', 'mod');
      await call('PUT', 'members/mem/mute', 'mod', {'hours': 1});
      await call('PUT', 'space', 'org', {'paused': true});

      final audit = await call('GET', 'audit', 'org');
      final items = audit.body['items'] as List;
      final actions = items.map((i) => i['action'] as String).toSet();

      expect(
        actions.containsAll(['report', 'hide', 'mute', 'pause', 'invite_create', 'join']),
        isTrue,
      );
      for (final item in items) {
        expect(item['actorUid'], isNotNull);
        expect(item['at'], isNotNull);
      }
    });

    test('Members list keys', () async {
      final mList = await call('GET', 'members', 'org');
      for (final m in items(mList)) {
        expect(m.keys.every((k) => ['uid', 'displayName', 'role'].contains(k)), isTrue);
      }
    });

    test('a fractional mute duration is rejected, not made indefinite', () async {
      final reply = await call('PUT', 'members/mem/mute', 'org', {'hours': 1.0});
      expect(reply.status, equals(400));
      expect(await safety.isMuted('mem', now), isFalse);
    });

    test('an organizer can lift a mute left over from before a promotion', () async {
      await call('PUT', 'members/mem/mute', 'org');
      await call('PUT', 'members/mem/role', 'org', {'role': 'organizer'});
      expect((await call('DELETE', 'members/mem/mute', 'org')).status, equals(200));
      expect(await safety.isMuted('mem', now), isFalse);
    });
  });
}
