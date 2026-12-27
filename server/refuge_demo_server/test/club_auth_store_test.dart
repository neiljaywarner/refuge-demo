import 'dart:io';

import 'package:postgres/postgres.dart' as pg;
import 'package:refuge_demo_server/club_auth/club_store.dart';
import 'package:refuge_demo_server/club_auth/postgres_club_store.dart';
import 'package:test/test.dart';

/// Runs the contract tests for any [ClubStore] implementation.
void storeContract(String name, Future<ClubStore> Function() create) {
  group(name, () {
    late ClubStore store;
    final now = DateTime.utc(2026, 1, 1);

    setUp(() async => store = await create());

    test('addMember does not overwrite an existing member', () async {
      final m1 = const ClubMember(uid: 'u1', displayName: 'Alice', role: ClubRole.member);
      final m2 = const ClubMember(uid: 'u1', displayName: 'Bob', role: ClubRole.organizer);
      await store.addMember(m1);
      await store.addMember(m2);
      final result = await store.member('u1');
      expect(result?.displayName, equals('Alice'));
      expect(result?.role, equals(ClubRole.member));
    });

    test(
      'redeemInvite adds the member and increments usesCount; a second uid gets null on maxUses 1',
      () async {
        final invite = ClubInvite(
          id: 'i1',
          codeHash: 'hash1',
          createdBy: 'admin',
          maxUses: 1,
          usesCount: 0,
          expiresAt: now.add(const Duration(days: 1)),
        );
        await store.createInvite(invite);

        final m1 = const ClubMember(uid: 'u1', displayName: 'Alice', role: ClubRole.member);
        final m2 = const ClubMember(uid: 'u2', displayName: 'Bob', role: ClubRole.member);

        final res1 = await store.redeemInvite('hash1', m1, now);
        expect(res1?.uid, equals('u1'));

        final res2 = await store.redeemInvite('hash1', m2, now);
        expect(res2, isNull);

        final invites = await store.invites();
        expect(invites.first.usesCount, equals(1));
      },
    );

    test('redeeming again with the same uid returns the member without consuming a use', () async {
      final invite = ClubInvite(
        id: 'i1',
        codeHash: 'hash1',
        createdBy: 'admin',
        maxUses: 1,
        usesCount: 0,
        expiresAt: now.add(const Duration(days: 1)),
      );
      await store.createInvite(invite);
      final m1 = const ClubMember(uid: 'u1', displayName: 'Alice', role: ClubRole.member);

      await store.redeemInvite('hash1', m1, now);
      final res2 = await store.redeemInvite('hash1', m1, now);

      expect(res2?.uid, equals('u1'));
      final invites = await store.invites();
      expect(invites.first.usesCount, equals(1));
    });

    test('expired and revoked invites return null; revokeInvite of unknown id is false', () async {
      final expired = ClubInvite(
        id: 'exp',
        codeHash: 'exp',
        createdBy: 'a',
        maxUses: 1,
        usesCount: 0,
        expiresAt: now.subtract(const Duration(days: 1)),
      );
      final revoked = ClubInvite(
        id: 'rev',
        codeHash: 'rev',
        createdBy: 'a',
        maxUses: 1,
        usesCount: 0,
        expiresAt: now.add(const Duration(days: 1)),
      );
      await store.createInvite(expired);
      await store.createInvite(revoked);
      await store.revokeInvite('rev', now);

      final m = const ClubMember(uid: 'u1', displayName: 'A', role: ClubRole.member);
      expect(await store.redeemInvite('exp', m, now), isNull);
      expect(await store.redeemInvite('rev', m, now), isNull);
      expect(await store.revokeInvite('nonexistent', now), isFalse);
    });

    test(
      'concurrent redeem: maxUses 2, Future.wait of 6 different uids -> exactly 2 non-null results',
      () async {
        final invite = ClubInvite(
          id: 'i1',
          codeHash: 'hash',
          createdBy: 'a',
          maxUses: 2,
          usesCount: 0,
          expiresAt: now.add(const Duration(days: 1)),
        );
        await store.createInvite(invite);

        final uids = ['u1', 'u2', 'u3', 'u4', 'u5', 'u6'];
        final tasks = uids.map(
          (id) => store.redeemInvite(
            'hash',
            ClubMember(uid: id, displayName: id, role: ClubRole.member),
            now,
          ),
        );

        final results = await Future.wait(tasks);
        final successful = results.whereType<ClubMember>().toList();

        expect(successful.length, equals(2));
        expect(await store.members().then((m) => m.length), equals(2));
      },
    );

    test(
      'setRole/removeMember: unknown uid -> MemberChange.notFound; only organizer cannot be demoted or removed',
      () async {
        final m1 = const ClubMember(uid: 'org', displayName: 'O', role: ClubRole.organizer);
        await store.addMember(m1);

        expect(await store.setRole('unknown', ClubRole.member), equals(MemberChange.notFound));
        expect(await store.removeMember('unknown'), equals(MemberChange.notFound));

        expect(await store.setRole('org', ClubRole.member), equals(MemberChange.lastOrganizer));
        expect(await store.removeMember('org'), equals(MemberChange.lastOrganizer));
      },
    );

    test('claimFirstOrganizer seats only the first caller', () async {
      const first = ClubMember(uid: 'a', displayName: 'Organizer', role: ClubRole.organizer);
      const second = ClubMember(uid: 'b', displayName: 'Organizer', role: ClubRole.organizer);
      expect((await store.claimFirstOrganizer(first))?.uid, 'a');
      expect(await store.claimFirstOrganizer(second), isNull);
      expect((await store.claimFirstOrganizer(first))?.uid, 'a');
      expect(await store.members(), hasLength(1));
    });

    test('concurrent claimFirstOrganizer promotes exactly one organizer', () async {
      final results = await Future.wait([
        store.claimFirstOrganizer(
          const ClubMember(uid: 'a', displayName: 'Organizer', role: ClubRole.organizer),
        ),
        store.claimFirstOrganizer(
          const ClubMember(uid: 'b', displayName: 'Organizer', role: ClubRole.organizer),
        ),
      ]);
      expect(results.whereType<ClubMember>(), hasLength(1));
      expect(await store.members(), hasLength(1));
      expect((await store.members()).single.role, ClubRole.organizer);
    });

    test('with two organizers one can be demoted', () async {
      await store.addMember(
        const ClubMember(uid: 'o1', displayName: 'O1', role: ClubRole.organizer),
      );
      await store.addMember(
        const ClubMember(uid: 'o2', displayName: 'O2', role: ClubRole.organizer),
      );

      expect(await store.setRole('o1', ClubRole.member), equals(MemberChange.ok));
      final members = await store.members();
      expect(members.any((m) => m.uid == 'o2' && m.role == ClubRole.organizer), isTrue);
    });
  });
}

void main() async {
  final env = Platform.environment;
  final host = env['CLUB_TEST_DB_HOST'];

  if (host != null && host.isNotEmpty) {
    final pool = pg.Pool<void>.withEndpoints([
      pg.Endpoint(
        host: host,
        port: int.parse(env['CLUB_TEST_DB_PORT'] ?? '5432'),
        database: env['CLUB_TEST_DB_NAME'] ?? 'refuge_club_test',
        username: env['CLUB_TEST_DB_USER'] ?? 'refuge_club_test',
        password: env['CLUB_TEST_DB_PASSWORD'] ?? '',
      ),
    ], settings: const pg.PoolSettings(maxConnectionCount: 8, sslMode: pg.SslMode.disable));

    setUpAll(() async => await ensureClubAuthSchema(pool));
    tearDownAll(() async => await pool.close());

    storeContract('PostgresClubStore', () async {
      await pool.execute('DELETE FROM club_members');
      await pool.execute('DELETE FROM club_invites');
      return PostgresClubStore(pool);
    });
  } else {
    storeContract('InMemoryClubStore', () async => InMemoryClubStore());
  }
}
