import 'dart:async';
import 'dart:convert';

import 'package:postgres/postgres.dart' as pg;
import 'package:serverpod/serverpod.dart';

/// Why a club signup or cancel did not change the sheet.
enum ClubSignupStatus {
  /// The write was stored, or a cancel had nothing left to remove.
  ok,

  /// The slot is at capacity.
  full,

  /// The display name is empty or longer than 24 characters.
  invalidName,

  /// The client id is missing or not a short token.
  invalidClient,

  /// No slot with that id exists in the club.
  missingSlot,
}

/// Outcome of [signupForClubSlot] or [cancelClubSignup].
class ClubSignupResult {
  /// Creates a result. [count] is the slot total after a successful signup.
  const ClubSignupResult(this.status, {this.count});

  /// How the write ended.
  final ClubSignupStatus status;

  /// Signups on the slot after a successful signup.
  final int? count;
}

/// A person stored on a [ClubSlotRecord].
class ClubSignupRecord {
  /// Creates a stored signup.
  const ClubSignupRecord({
    required this.clientId,
    required this.displayName,
    required this.createdAt,
  });

  /// Guest token from the browser.
  final String clientId;

  /// Trimmed name shown on the sheet.
  final String displayName;

  /// When the row was inserted, in UTC.
  final DateTime createdAt;

  /// JSON object returned inside a slot.
  Map<String, Object?> toJson({required String? viewerId}) => {
    if (clientId == viewerId) 'clientId': clientId,
    'displayName': displayName,
    'createdAt': createdAt.toUtc().toIso8601String(),
  };
}

/// One club slot plus the signups currently on it.
class ClubSlotRecord {
  /// Creates a slot record.
  ClubSlotRecord({
    required this.id,
    required this.club,
    required this.label,
    required this.startsAt,
    required this.capacity,
    required this.signups,
  });

  /// Slot id.
  final String id;

  /// Club slug.
  final String club;

  /// Sheet label.
  final String label;

  /// Start time in UTC.
  final DateTime startsAt;

  /// Cap, or null when unlimited.
  final int? capacity;

  /// Signups, oldest first.
  final List<ClubSignupRecord> signups;

  /// Stored signup count.
  int get count => signups.length;

  /// JSON object for `GET /api/v1/clubs/{club}/slots`.
  Map<String, Object?> toJson({required String? viewerId}) => {
    'id': id,
    'club': club,
    'label': label,
    'startsAt': startsAt.toUtc().toIso8601String(),
    'capacity': capacity,
    'count': count,
    'signups': [
      for (final signup in signups) signup.toJson(viewerId: viewerId),
    ],
  };
}

/// Creates club tables and the Cedar Hollow tee times. Safe to run twice.
Future<void> ensureClubSchema(pg.Pool<void> pool) async {
  await pool.execute('''
    CREATE TABLE IF NOT EXISTS club_slots (
      id TEXT PRIMARY KEY,
      club TEXT NOT NULL,
      label TEXT NOT NULL,
      starts_at TIMESTAMPTZ NOT NULL,
      capacity INT NULL
    );
  ''');
  await pool.execute('''
    CREATE TABLE IF NOT EXISTS club_signups (
      slot_id TEXT NOT NULL REFERENCES club_slots(id),
      client_id TEXT NOT NULL,
      display_name TEXT NOT NULL,
      created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
      PRIMARY KEY (slot_id, client_id)
    );
  ''');
  await pool.execute('''
    CREATE INDEX IF NOT EXISTS idx_club_slots_club_starts
      ON club_slots (club, starts_at);
  ''');
  await pool.execute('''
    CREATE INDEX IF NOT EXISTS idx_club_signups_client
      ON club_signups (client_id);
  ''');
  // Saturday 28 Nov 2026, America/Chicago (CST, UTC-6). Idempotent.
  await pool.execute('''
    INSERT INTO club_slots (id, club, label, starts_at, capacity) VALUES
      ('cedar-0730', 'cedar-hollow', '7:30 AM', '2026-11-28T13:30:00Z', 4),
      ('cedar-0740', 'cedar-hollow', '7:40 AM', '2026-11-28T13:40:00Z', 4),
      ('cedar-0750', 'cedar-hollow', '7:50 AM', '2026-11-28T13:50:00Z', 4),
      ('cedar-0800', 'cedar-hollow', '8:00 AM', '2026-11-28T14:00:00Z', 4),
      ('cedar-0810', 'cedar-hollow', '8:10 AM', '2026-11-28T14:10:00Z', 4),
      ('cedar-0820', 'cedar-hollow', '8:20 AM', '2026-11-28T14:20:00Z', 4)
    ON CONFLICT (id) DO NOTHING;
  ''');
  // Lakeside Run Club pace groups. capacity NULL means no cap.
  // One club slug per group run, so the existing move keeps a guest in a
  // single pace group for that run and still allows a different run.
  // Times are America/Chicago (CST, UTC-6). Idempotent.
  await pool.execute('''
    INSERT INTO club_slots (id, club, label, starts_at, capacity) VALUES
      ('lakeside-tue-easy', 'lakeside-tuesday', 'Easy · 11:00+ /mi', '2026-11-24T12:00:00Z', NULL),
      ('lakeside-tue-steady', 'lakeside-tuesday', 'Steady · 9:30 /mi', '2026-11-24T12:01:00Z', NULL),
      ('lakeside-tue-fast', 'lakeside-tuesday', 'Fast · 8:00 /mi', '2026-11-24T12:02:00Z', NULL),
      ('lakeside-thu-walk', 'lakeside-thursday', 'Walk/Run · 13:00+ /mi', '2026-11-27T00:00:00Z', NULL),
      ('lakeside-thu-easy', 'lakeside-thursday', 'Easy · 11:00 /mi', '2026-11-27T00:01:00Z', NULL),
      ('lakeside-thu-steady', 'lakeside-thursday', 'Steady · 9:30 /mi', '2026-11-27T00:02:00Z', NULL),
      ('lakeside-sat-easy', 'lakeside-saturday', 'Easy · 11:00+ /mi', '2026-11-28T13:00:00Z', NULL),
      ('lakeside-sat-steady', 'lakeside-saturday', 'Steady · 9:30 /mi', '2026-11-28T13:01:00Z', NULL),
      ('lakeside-sat-fast', 'lakeside-saturday', 'Fast · 8:00 /mi', '2026-11-28T13:02:00Z', NULL)
    ON CONFLICT (id) DO NOTHING;
  ''');
}

/// Returns [club]'s slots with signups, earliest start first.
Future<List<ClubSlotRecord>> fetchClubSlots(
  pg.Pool<void> pool,
  String club,
) async {
  final rows = await pool.execute(
    pg.Sql.named('''
      SELECT s.id, s.club, s.label, s.starts_at, s.capacity,
             g.client_id, g.display_name, g.created_at
      FROM club_slots s
      LEFT JOIN club_signups g ON g.slot_id = s.id
      WHERE s.club = @club
      ORDER BY s.starts_at ASC, s.id ASC, g.created_at ASC, g.client_id ASC
    '''),
    parameters: {'club': club},
  );
  final slots = <String, ClubSlotRecord>{};
  for (final row in rows) {
    final id = row[0].toString();
    final slot = slots.putIfAbsent(
      id,
      () => ClubSlotRecord(
        id: id,
        club: row[1].toString(),
        label: row[2].toString(),
        startsAt: _asTime(row[3]),
        capacity: _asIntOrNull(row[4]),
        signups: [],
      ),
    );
    if (row[5] != null) {
      slot.signups.add(
        ClubSignupRecord(
          clientId: row[5].toString(),
          displayName: row[6].toString(),
          createdAt: _asTime(row[7]),
        ),
      );
    }
  }
  return slots.values.toList();
}

/// Takes a slot for one guest.
///
/// The slot row is locked, so two requests for the last place cannot both
/// succeed. A guest already on another slot in the same club is moved.
Future<ClubSignupResult> signupForClubSlot(
  pg.Pool<void> pool, {
  required String club,
  required String slotId,
  required String clientId,
  required String displayName,
}) async {
  if (!_validClientId(clientId)) {
    return const ClubSignupResult(ClubSignupStatus.invalidClient);
  }
  final name = _normalizeDisplayName(displayName);
  if (name == null) {
    return const ClubSignupResult(ClubSignupStatus.invalidName);
  }

  try {
    final count = await pool.runTx((tx) async {
      await tx.execute(
        pg.Sql.named(
          'SELECT pg_advisory_xact_lock(hashtext(@club), hashtext(@client_id))',
        ),
        parameters: {'club': club, 'client_id': clientId},
      );
      final locked = await tx.execute(
        pg.Sql.named('''
          SELECT capacity FROM club_slots
          WHERE id = @id AND club = @club
          FOR UPDATE
        '''),
        parameters: {'id': slotId, 'club': club},
      );
      if (locked.isEmpty) {
        throw const _Rejected(ClubSignupStatus.missingSlot);
      }
      final capacity = _asIntOrNull(locked.first[0]);
      final already = await tx.execute(
        pg.Sql.named('''
          SELECT 1 FROM club_signups
          WHERE slot_id = @id AND client_id = @client_id
        '''),
        parameters: {'id': slotId, 'client_id': clientId},
      );
      if (already.isNotEmpty) {
        await tx.execute(
          pg.Sql.named('''
            UPDATE club_signups
            SET display_name = @display_name
            WHERE slot_id = @id AND client_id = @client_id
          '''),
          parameters: {
            'display_name': name,
            'id': slotId,
            'client_id': clientId,
          },
        );
        return _countSignups(tx, slotId);
      }

      final count = await _countSignups(tx, slotId);
      if (capacity != null && count >= capacity) {
        throw const _Rejected(ClubSignupStatus.full);
      }
      await tx.execute(
        pg.Sql.named('''
          DELETE FROM club_signups
          WHERE client_id = @client_id
            AND slot_id <> @id
            AND slot_id IN (SELECT id FROM club_slots WHERE club = @club)
        '''),
        parameters: {'client_id': clientId, 'id': slotId, 'club': club},
      );
      await tx.execute(
        pg.Sql.named('''
          INSERT INTO club_signups (slot_id, client_id, display_name)
          VALUES (@id, @client_id, @display_name)
        '''),
        parameters: {'id': slotId, 'client_id': clientId, 'display_name': name},
      );
      return count + 1;
    });
    return ClubSignupResult(ClubSignupStatus.ok, count: count);
  } on _Rejected catch (error) {
    return ClubSignupResult(error.status);
  }
}

/// Removes one guest from a slot. A second cancel is still [ClubSignupStatus.ok].
Future<ClubSignupResult> cancelClubSignup(
  pg.Pool<void> pool, {
  required String club,
  required String slotId,
  required String clientId,
}) async {
  if (!_validClientId(clientId)) {
    return const ClubSignupResult(ClubSignupStatus.invalidClient);
  }
  final removed = await pool.runTx((tx) async {
    final locked = await tx.execute(
      pg.Sql.named('''
        SELECT 1 FROM club_slots
        WHERE id = @id AND club = @club
        FOR UPDATE
      '''),
      parameters: {'id': slotId, 'club': club},
    );
    if (locked.isEmpty) return false;
    await tx.execute(
      pg.Sql.named('''
        DELETE FROM club_signups
        WHERE slot_id = @id AND client_id = @client_id
      '''),
      parameters: {'id': slotId, 'client_id': clientId},
    );
    return true;
  });
  if (!removed) {
    return const ClubSignupResult(ClubSignupStatus.missingSlot);
  }
  return const ClubSignupResult(ClubSignupStatus.ok);
}

/// HTTP route for `/api/v1/clubs/**`.
class ClubApiRoute extends Route {
  /// Creates the route backed by [pool].
  ClubApiRoute(this.pool)
    : super(methods: const {Method.get, Method.post, Method.delete});

  /// Database pool for this app container.
  final pg.Pool<void> pool;

  static final _slotsPath = RegExp(r'^/api/v1/clubs/([a-z0-9-]+)/slots$');
  static final _signupPath = RegExp(
    r'^/api/v1/clubs/([a-z0-9-]+)/slots/([a-z0-9-]+)/signup$',
  );

  @override
  FutureOr<Result> handleCall(Session session, Request request) async {
    final path = request.url.path;
    final slotsMatch = _slotsPath.firstMatch(path);
    if (slotsMatch != null) {
      if (request.method != Method.get) {
        return _json(405, {'error': 'method_not_allowed'});
      }
      final club = slotsMatch.group(1)!;
      final viewerId = request.headers['x-club-guest']?.singleOrNull;
      final slots = await fetchClubSlots(pool, club);
      return _json(200, {
        'club': club,
        'slots': [for (final slot in slots) slot.toJson(viewerId: viewerId)],
      });
    }

    final signupMatch = _signupPath.firstMatch(path);
    if (signupMatch == null) {
      return _json(404, {'error': 'not_found'});
    }
    final club = signupMatch.group(1)!;
    final slotId = signupMatch.group(2)!;
    final body = await _readObject(request);
    if (body == null) {
      return _json(400, {'error': 'invalid_json'});
    }
    final clientId = (body['clientId'] ?? '').toString();
    if (request.method == Method.post) {
      final result = await signupForClubSlot(
        pool,
        club: club,
        slotId: slotId,
        clientId: clientId,
        displayName: (body['displayName'] ?? '').toString(),
      );
      return _signupResponse(result);
    }
    if (request.method == Method.delete) {
      final result = await cancelClubSignup(
        pool,
        club: club,
        slotId: slotId,
        clientId: clientId,
      );
      return _signupResponse(result);
    }
    return _json(405, {'error': 'method_not_allowed'});
  }
}

Response _signupResponse(ClubSignupResult result) {
  return switch (result.status) {
    ClubSignupStatus.ok => _json(200, {'ok': true, 'count': result.count}),
    ClubSignupStatus.full => _json(409, {'error': 'full'}),
    ClubSignupStatus.invalidName => _json(400, {'error': 'invalid_name'}),
    ClubSignupStatus.invalidClient => _json(400, {'error': 'invalid_client'}),
    ClubSignupStatus.missingSlot => _json(404, {'error': 'missing_slot'}),
  };
}

Response _json(int status, Object payload) {
  return Response(
    status,
    headers: Headers.fromMap({
      'cache-control': ['private, no-store'],
    }),
    body: Body.fromString(jsonEncode(payload), mimeType: MimeType.json),
  );
}

Future<Map<String, dynamic>?> _readObject(Request request) async {
  final raw = await request.readAsString();
  if (raw.trim().isEmpty) return <String, dynamic>{};
  try {
    final decoded = jsonDecode(raw);
    if (decoded is Map<String, dynamic>) return decoded;
    if (decoded is Map) {
      return decoded.map((key, value) => MapEntry(key.toString(), value));
    }
  } on FormatException {
    return null;
  }
  return null;
}

Future<int> _countSignups(pg.TxSession tx, String slotId) async {
  final rows = await tx.execute(
    pg.Sql.named('SELECT COUNT(*) FROM club_signups WHERE slot_id = @id'),
    parameters: {'id': slotId},
  );
  return _asIntOrNull(rows.first[0]) ?? 0;
}

String? _normalizeDisplayName(String raw) {
  final name = raw.trim();
  if (name.isEmpty || name.runes.length > 24) return null;
  if (name.runes.any((rune) => rune < 32)) return null;
  return name;
}

bool _validClientId(String raw) {
  return RegExp(r'^[A-Za-z0-9_-]{1,64}$').hasMatch(raw);
}

int? _asIntOrNull(Object? value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is BigInt) return value.toInt();
  return int.tryParse(value.toString());
}

DateTime _asTime(Object? value) {
  if (value is DateTime) return value.toUtc();
  return DateTime.parse(value.toString()).toUtc();
}

class _Rejected implements Exception {
  const _Rejected(this.status);
  final ClubSignupStatus status;
}
