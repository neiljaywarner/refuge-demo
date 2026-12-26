import 'dart:io';

import 'package:postgres/postgres.dart' as pg;
import 'package:refuge_demo_server/club_auth/memory_safety_store.dart';
import 'package:refuge_demo_server/club_auth/club_store.dart';
import 'package:refuge_demo_server/club_auth/postgres_club_store.dart';
import 'package:refuge_demo_server/club_auth/postgres_safety_store.dart';
import 'package:refuge_demo_server/club_auth/safety_store.dart';
import 'package:test/test.dart';

final _now = DateTime.utc(2026);

AuditRecord _audit(String action) =>
    AuditRecord(actorUid: 'mod', action: action, target: 't', at: _now);

ClubContent _content(String id, String author, {String? to}) =>
    ClubContent(id: id, authorUid: author, text: id, createdAt: _now, toUid: to);

void _contract(String name, Future<SafetyStore> Function() create) {
  group(name, () {
    late SafetyStore store;
    setUp(() async => store = await create());

    test('pause and direct messages default off and persist', () async {
      expect(await store.paused(), isFalse);
      expect(await store.dmEnabled(), isFalse);
      expect(await store.dmOptIn('a'), isFalse);
      await store.setPaused(true, _audit('pause'));
      await store.setDmEnabled(true, _audit('dm_on'));
      await store.setDmOptIn('a', true, _audit('dm_allow'));
      expect(await store.paused(), isTrue);
      expect(await store.dmEnabled(), isTrue);
      expect(await store.dmOptIn('a'), isTrue);
    });

    test('timed and indefinite mutes', () async {
      final later = _now.add(const Duration(days: 365));
      await store.mute('a', null, _audit('mute'));
      await store.mute('b', _now.add(const Duration(hours: 1)), _audit('mute'));
      expect(await store.isMuted('a', later), isTrue);
      expect(await store.isMuted('b', _now), isTrue);
      expect(await store.isMuted('b', later), isFalse);
      await store.unmute('a', _audit('unmute'));
      expect(await store.isMuted('a', _now), isFalse);
    });

    test('one report per member, and hiding clears the queue', () async {
      await store.addContent(_content('p1', 'a'));
      final report = ContentReport(
        contentId: 'p1',
        reporterUid: 'b',
        reason: 'safety',
        createdAt: _now,
      );
      await store.addReport(report, _audit('report'));
      await store.addReport(report, _audit('report'));
      expect(await store.reports(), hasLength(1));
      expect(await store.auditLog(), hasLength(1));
      await store.hide('p1', _audit('hide'));
      expect((await store.content('p1'))!.hidden, isTrue);
      expect(await store.reports(), isEmpty);
    });

    test('direct messages stay with their two members', () async {
      await store.addContent(_content('p1', 'a'));
      await store.addContent(_content('m1', 'a', to: 'b'));
      expect((await store.posts()).map((c) => c.id), ['p1']);
      expect((await store.messagesFor('a')).map((c) => c.id), ['m1']);
      expect((await store.messagesFor('b')).map((c) => c.id), ['m1']);
      expect(await store.messagesFor('c'), isEmpty);
    });

    test('audit keeps order', () async {
      await store.record(_audit('join'));
      await store.setPaused(true, _audit('pause'));
      expect((await store.auditLog()).map((a) => a.action), ['join', 'pause']);
    });
  });
}

void main() {
  _contract('memory', () async => InMemorySafetyStore());

  final env = Platform.environment;
  final host = env['CLUB_TEST_DB_HOST'] ?? '';
  if (host.isEmpty) return;

  group('postgres', () {
    late pg.Pool<void> pool;
    setUpAll(() {
      pool = pg.Pool<void>.withEndpoints([
        pg.Endpoint(
          host: host,
          port: int.parse(env['CLUB_TEST_DB_PORT'] ?? '5432'),
          database: env['CLUB_TEST_DB_NAME'] ?? 'refuge_club_test',
          username: env['CLUB_TEST_DB_USER'] ?? 'refuge_club_test',
          password: env['CLUB_TEST_DB_PASSWORD'] ?? '',
        ),
      ], settings: const pg.PoolSettings(maxConnectionCount: 8, sslMode: pg.SslMode.disable));
    });
    tearDownAll(() => pool.close());

    Future<SafetyStore> fresh() async {
      for (final table in const [
        'club_content',
        'club_reports',
        'club_mutes',
        'club_settings',
        'club_dm_optin',
        'club_audit',
      ]) {
        await pool.execute('DROP TABLE IF EXISTS $table');
      }
      await ensureClubSafetySchema(pool);
      await ensureClubSafetySchema(pool);
      return PostgresSafetyStore(pool);
    }

    _contract('store', fresh);

    test('membership changes commit with their audit record', () async {
      final safety = await fresh();
      for (final table in const ['club_members', 'club_invites']) {
        await pool.execute('DROP TABLE IF EXISTS $table');
      }
      await ensureClubAuthSchema(pool);
      final club = PostgresClubStore(pool);
      final invite = ClubInvite(
        id: 'i1',
        codeHash: 'h1',
        createdBy: 'a',
        maxUses: 1,
        usesCount: 0,
        expiresAt: _now.add(const Duration(days: 1)),
      );
      const member = ClubMember(uid: 'b', displayName: 'B', role: .member);
      await club.createInvite(invite, audit: _audit('invite_create'));
      await club.redeemInvite('h1', member, _now, audit: _audit('join'));
      await club.redeemInvite('h1', member, _now, audit: _audit('join'));
      await club.setRole('b', .moderator, audit: _audit('role'));
      await club.removeMember('b', audit: _audit('remove_member'));
      await club.removeMember('b', audit: _audit('remove_member'));
      await club.revokeInvite('i1', _now, audit: _audit('invite_revoke'));
      await club.revokeInvite('missing', _now, audit: _audit('invite_revoke'));
      expect((await safety.auditLog()).map((a) => a.action), [
        'invite_create',
        'join',
        'role',
        'remove_member',
        'invite_revoke',
      ]);
    });

    test('the database refuses to edit or erase the audit log', () async {
      await (await fresh()).record(_audit('join'));
      for (final statement in const [
        'DELETE FROM club_audit',
        "UPDATE club_audit SET action = 'x'",
        'TRUNCATE club_audit',
      ]) {
        await expectLater(pool.execute(statement), throwsA(isA<pg.ServerException>()));
      }
    });
  });
}
