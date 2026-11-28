import 'dart:io';

import 'package:postgres/postgres.dart' as pg;
import 'package:refuge_demo_server/club_slots.dart';
import 'package:refuge_demo_server/server.dart';
import 'package:test/test.dart';

void main() {
  late pg.Pool<void> pool;

  setUpAll(() async {
    pool = openClubTestPool();
    await ensureDemoSchema(pool);
    await ensureDemoSchema(pool);
    await pool.execute('DELETE FROM club_signups;');
  });

  tearDown(() async {
    await pool.execute('DELETE FROM club_signups;');
  });

  tearDownAll(() async {
    await pool.close();
  });

  test('seeds six Cedar Hollow tee times idempotently', () async {
    final slots = await fetchClubSlots(pool, 'cedar-hollow');
    expect(slots.map((slot) => slot.label), [
      '7:30 AM',
      '7:40 AM',
      '7:50 AM',
      '8:00 AM',
      '8:10 AM',
      '8:20 AM',
    ]);
    expect(slots.every((slot) => slot.capacity == 4), isTrue);
    expect(slots.every((slot) => slot.count == 0), isTrue);
  });

  test(
    'the fifth signup on one tee time is rejected and the count stays at 4',
    () async {
      const slotId = 'cedar-0800';
      for (var i = 1; i <= 4; i++) {
        final result = await signupForClubSlot(
          pool,
          club: 'cedar-hollow',
          slotId: slotId,
          clientId: 'cap-$i',
          displayName: 'Guest $i',
        );
        expect(result.status, ClubSignupStatus.ok, reason: 'signup $i');
      }

      final full = await signupForClubSlot(
        pool,
        club: 'cedar-hollow',
        slotId: slotId,
        clientId: 'cap-5',
        displayName: 'Guest 5',
      );
      expect(full.status, ClubSignupStatus.full);

      final slot = await oneSlot(pool, slotId);
      expect(slot.count, 4);
      expect(slot.signups.map((signup) => signup.clientId), [
        'cap-1',
        'cap-2',
        'cap-3',
        'cap-4',
      ]);
    },
  );

  test('two signups racing for the last spot never exceed 4', () async {
    const slotId = 'cedar-0750';
    for (var i = 1; i <= 3; i++) {
      final result = await signupForClubSlot(
        pool,
        club: 'cedar-hollow',
        slotId: slotId,
        clientId: 'race-seed-$i',
        displayName: 'Seed $i',
      );
      expect(result.status, ClubSignupStatus.ok);
    }

    final raced = await Future.wait([
      signupForClubSlot(
        pool,
        club: 'cedar-hollow',
        slotId: slotId,
        clientId: 'race-a',
        displayName: 'Race A',
      ),
      signupForClubSlot(
        pool,
        club: 'cedar-hollow',
        slotId: slotId,
        clientId: 'race-b',
        displayName: 'Race B',
      ),
    ]);

    expect(
      raced.where((result) => result.status == ClubSignupStatus.ok),
      hasLength(1),
    );
    expect(
      raced.where((result) => result.status == ClubSignupStatus.full),
      hasLength(1),
    );
    expect((await oneSlot(pool, slotId)).count, 4);
  });

  test('a golf guest keeps only one tee time', () async {
    final first = await signupForClubSlot(
      pool,
      club: 'cedar-hollow',
      slotId: 'cedar-0810',
      clientId: 'mover',
      displayName: 'Guest Birch',
    );
    expect(first.status, ClubSignupStatus.ok);

    final moved = await signupForClubSlot(
      pool,
      club: 'cedar-hollow',
      slotId: 'cedar-0820',
      clientId: 'mover',
      displayName: '  Guest Birch  ',
    );
    expect(moved.status, ClubSignupStatus.ok);

    expect((await oneSlot(pool, 'cedar-0810')).count, 0);
    final kept = await oneSlot(pool, 'cedar-0820');
    expect(kept.count, 1);
    expect(kept.signups.single.displayName, 'Guest Birch');
  });

  test(
    'rejects an empty or overlong display name and an unknown slot',
    () async {
      expect(
        (await signupForClubSlot(
          pool,
          club: 'cedar-hollow',
          slotId: 'cedar-0740',
          clientId: 'name-1',
          displayName: '   ',
        )).status,
        ClubSignupStatus.invalidName,
      );
      expect(
        (await signupForClubSlot(
          pool,
          club: 'cedar-hollow',
          slotId: 'cedar-0740',
          clientId: 'name-1',
          displayName: 'A' * 25,
        )).status,
        ClubSignupStatus.invalidName,
      );
      expect(
        (await signupForClubSlot(
          pool,
          club: 'cedar-hollow',
          slotId: 'missing-slot',
          clientId: 'name-1',
          displayName: 'Guest Birch',
        )).status,
        ClubSignupStatus.missingSlot,
      );
      expect((await oneSlot(pool, 'cedar-0740')).count, 0);
    },
  );

  test('cancel removes the guest and a second cancel stays ok', () async {
    final joined = await signupForClubSlot(
      pool,
      club: 'cedar-hollow',
      slotId: 'cedar-0730',
      clientId: 'cancel-me',
      displayName: 'Guest Cedar',
    );
    expect(joined.status, ClubSignupStatus.ok);

    expect(
      (await cancelClubSignup(
        pool,
        club: 'cedar-hollow',
        slotId: 'cedar-0730',
        clientId: 'cancel-me',
      )).status,
      ClubSignupStatus.ok,
    );
    expect((await oneSlot(pool, 'cedar-0730')).count, 0);
    expect(
      (await cancelClubSignup(
        pool,
        club: 'cedar-hollow',
        slotId: 'cedar-0730',
        clientId: 'cancel-me',
      )).status,
      ClubSignupStatus.ok,
    );
  });

  test('an unlimited slot accepts more than four signups', () async {
    await pool.execute('''
      INSERT INTO club_slots (id, club, label, starts_at, capacity)
      VALUES ('open-extra', 'capacity-probe', 'Open', '2026-11-28T16:00:00Z', NULL)
      ON CONFLICT (id) DO NOTHING;
    ''');

    for (var i = 1; i <= 5; i++) {
      final result = await signupForClubSlot(
        pool,
        club: 'capacity-probe',
        slotId: 'open-extra',
        clientId: 'open-$i',
        displayName: 'Guest $i',
      );
      expect(result.status, ClubSignupStatus.ok);
    }
    expect(
      (await oneSlot(pool, 'open-extra', club: 'capacity-probe')).count,
      5,
    );
  });

  test('seeds Lakeside pace groups with no cap and one RSVP per run', () async {
    final saturday = await fetchClubSlots(pool, 'lakeside-saturday');
    expect(saturday.map((slot) => slot.id), [
      'lakeside-sat-easy',
      'lakeside-sat-steady',
      'lakeside-sat-fast',
    ]);
    expect(saturday.map((slot) => slot.label), [
      'Easy · 11:00+ /mi',
      'Steady · 9:30 /mi',
      'Fast · 8:00 /mi',
    ]);
    expect(saturday.every((slot) => slot.capacity == null), isTrue);

    final tuesday = await fetchClubSlots(pool, 'lakeside-tuesday');
    expect(tuesday.map((slot) => slot.label), [
      'Easy · 11:00+ /mi',
      'Steady · 9:30 /mi',
      'Fast · 8:00 /mi',
    ]);
    final thursday = await fetchClubSlots(pool, 'lakeside-thursday');
    expect(thursday.map((slot) => slot.label), [
      'Walk/Run · 13:00+ /mi',
      'Easy · 11:00 /mi',
      'Steady · 9:30 /mi',
    ]);

    expect(
      (await signupForClubSlot(
        pool,
        club: 'lakeside-saturday',
        slotId: 'lakeside-sat-easy',
        clientId: 'pace-mover',
        displayName: 'Guest Willow',
      )).status,
      ClubSignupStatus.ok,
    );
    expect(
      (await signupForClubSlot(
        pool,
        club: 'lakeside-tuesday',
        slotId: 'lakeside-tue-easy',
        clientId: 'pace-mover',
        displayName: 'Guest Willow',
      )).status,
      ClubSignupStatus.ok,
    );
    expect(
      (await oneSlot(
        pool,
        'lakeside-sat-easy',
        club: 'lakeside-saturday',
      )).count,
      1,
    );

    expect(
      (await signupForClubSlot(
        pool,
        club: 'lakeside-saturday',
        slotId: 'lakeside-sat-steady',
        clientId: 'pace-mover',
        displayName: 'Guest Willow',
      )).status,
      ClubSignupStatus.ok,
    );
    expect(
      (await oneSlot(
        pool,
        'lakeside-sat-easy',
        club: 'lakeside-saturday',
      )).count,
      0,
    );
    expect(
      (await oneSlot(
        pool,
        'lakeside-sat-steady',
        club: 'lakeside-saturday',
      )).count,
      1,
    );
    expect(
      (await oneSlot(
        pool,
        'lakeside-tue-easy',
        club: 'lakeside-tuesday',
      )).count,
      1,
    );

    for (var i = 1; i <= 5; i++) {
      expect(
        (await signupForClubSlot(
          pool,
          club: 'lakeside-saturday',
          slotId: 'lakeside-sat-fast',
          clientId: 'fast-$i',
          displayName: 'Guest $i',
        )).status,
        ClubSignupStatus.ok,
        reason: 'uncapped signup $i',
      );
    }
    final fast = await oneSlot(
      pool,
      'lakeside-sat-fast',
      club: 'lakeside-saturday',
    );
    expect(fast.count, 5);
    expect(fast.signups.take(3).map((signup) => signup.displayName), [
      'Guest 1',
      'Guest 2',
      'Guest 3',
    ]);
  });
}

pg.Pool<void> openClubTestPool() {
  final env = Platform.environment;
  final host = env['CLUB_TEST_DB_HOST'] ?? '';
  if (host.isEmpty) {
    fail('CLUB_TEST_DB_HOST is required');
  }
  return pg.Pool.withEndpoints(
    [
      pg.Endpoint(
        host: host,
        port: int.parse(env['CLUB_TEST_DB_PORT'] ?? '5432'),
        database: env['CLUB_TEST_DB_NAME'] ?? 'refuge_club_test',
        username: env['CLUB_TEST_DB_USER'] ?? 'refuge_club_test',
        password: env['CLUB_TEST_DB_PASSWORD'] ?? '',
      ),
    ],
    settings: const pg.PoolSettings(
      maxConnectionCount: 8,
      sslMode: pg.SslMode.disable,
    ),
  );
}

Future<ClubSlotRecord> oneSlot(
  pg.Pool<void> pool,
  String id, {
  String club = 'cedar-hollow',
}) async {
  final slots = await fetchClubSlots(pool, club);
  return slots.singleWhere((slot) => slot.id == id);
}
