import 'dart:async';
import 'dart:convert';

import 'package:postgres/postgres.dart' as pg;
import 'package:serverpod/serverpod.dart';

import 'server.dart';

/// Allowed PowerSync write operations accepted by `POST /api/v1/sync/batch`.
enum SyncCrudOp {
  /// Full upsert of a row.
  put,

  /// Partial column update of an existing row.
  patch,

  /// Deletion of a row by primary key.
  delete,
}

/// Validation failure mapped cleanly to HTTP `400`.
class SyncBatchValidationException implements Exception {
  /// Creates a boundary validation error with an API [code] and [message].
  const SyncBatchValidationException(this.code, this.message);

  /// Machine-readable error code returned to the client.
  final String code;

  /// Human-readable reason (free of secrets or SQL internals).
  final String message;

  @override
  String toString() => 'SyncBatchValidationException($code): $message';
}

/// One validated PowerSync CRUD batch entry.
class SyncBatchEntry {
  /// Creates a validated batch entry.
  const SyncBatchEntry({
    required this.op,
    required this.table,
    required this.id,
    this.spaceName,
    this.title,
    this.body,
    this.authorId,
  });

  /// Operation kind (`put`, `patch`, or `delete`).
  final SyncCrudOp op;

  /// Target allowlisted table name.
  final String table;

  /// Row primary key id.
  final String id;

  /// Optional space name for `demo_posts`.
  final String? spaceName;

  /// Optional post title for `demo_posts`.
  final String? title;

  /// Optional post body for `demo_posts`.
  final String? body;

  /// Optional explicit author id (defaults to tenant seed persona).
  final String? authorId;
}

/// Flavor-specific seed profile so tenants never share default brand copy.
class TenantSeedSpec {
  /// Creates a seed definition for one tenant flavor.
  const TenantSeedSpec({
    required this.personaId,
    required this.handle,
    required this.displayName,
    required this.roleLabel,
    required this.avatarColor,
    required this.bio,
    required this.postId,
    required this.spaceName,
    required this.postTitle,
    required this.postBody,
    required this.callId,
    required this.callTitle,
    required this.callHost,
    required this.roomCode,
  });

  /// Seeded persona id.
  final String personaId;

  /// Unique persona handle.
  final String handle;

  /// Community/persona display name.
  final String displayName;

  /// Role badge label.
  final String roleLabel;

  /// Hex color token.
  final String avatarColor;

  /// Short persona bio.
  final String bio;

  /// Initial post primary key.
  final String postId;

  /// Initial discussion space name.
  final String spaceName;

  /// Initial post title.
  final String postTitle;

  /// Initial post body.
  final String postBody;

  /// Initial call primary key.
  final String callId;

  /// Initial call title.
  final String callTitle;

  /// Initial call host name.
  final String callHost;

  /// Room code slug.
  final String roomCode;
}

const _demoSeed = TenantSeedSpec(
  personaId: 'demo-persona-1',
  handle: 'maya_northstar',
  displayName: 'Northstar Maker Collective',
  roleLabel: 'Organizer',
  avatarColor: '#2563EB',
  bio: 'Workshop organizer sharing calm async maker notes.',
  postId: 'demo-post-1',
  spaceName: 'Show & Tell',
  postTitle: 'Quiet workspace setup for weekend electronics projects',
  postBody: 'Sharing bench notes and noise-reducing layout tips for Saturday builds.',
  callId: 'demo-call-1',
  callTitle: 'Saturday Builder Check-In',
  callHost: 'Maya Chen',
  roomCode: 'demo-builders',
);

const _bemaSeed = TenantSeedSpec(
  personaId: 'bemademo-persona-1',
  handle: 'alex_study',
  displayName: 'Study Group Demo',
  roleLabel: 'Facilitator',
  avatarColor: '#0D9488',
  bio: 'Coordinator sharing weekly reading notes and discussion prompts.',
  postId: 'bemademo-post-1',
  spaceName: 'Weekly Discussion',
  postTitle: 'Reading notes for this week',
  postBody: 'Summary questions and quiet reflection prompts for the weekly group.',
  callId: 'bemademo-call-1',
  callTitle: 'Weekly Study Gathering',
  callHost: 'Alex Rivera',
  roomCode: 'study-weekly',
);

/// Returns flavor-isolated seed content with zero cross-tenant brand strings.
TenantSeedSpec tenantSeedForFlavor(String flavor) => flavor == 'demo' ? _demoSeed : _bemaSeed;

/// Seeds initial persona, post, and call rows idempotently for [flavor].
Future<void> ensureTenantSeed(pg.Pool<void> pool, String flavor) async {
  final seed = tenantSeedForFlavor(flavor);
  await pool.runTx((tx) async {
    await tx.execute(
      pg.Sql.named('''
        INSERT INTO demo_personas (id, handle, display_name, role_label, avatar_color, bio)
        VALUES (@id, @handle, @displayName, @roleLabel, @avatarColor, @bio)
        ON CONFLICT (id) DO NOTHING
      '''),
      parameters: {
        'id': seed.personaId,
        'handle': seed.handle,
        'displayName': seed.displayName,
        'roleLabel': seed.roleLabel,
        'avatarColor': seed.avatarColor,
        'bio': seed.bio,
      },
    );
    await tx.execute(
      pg.Sql.named('''
        INSERT INTO demo_posts (id, author_id, space_name, title, body)
        VALUES (@id, @authorId, @spaceName, @title, @body)
        ON CONFLICT (id) DO NOTHING
      '''),
      parameters: {
        'id': seed.postId,
        'authorId': seed.personaId,
        'spaceName': seed.spaceName,
        'title': seed.postTitle,
        'body': seed.postBody,
      },
    );
    await tx.execute(
      pg.Sql.named('''
        INSERT INTO demo_calls (id, title, host_name, starts_at, room_code)
        VALUES (@id, @title, @hostName, NOW() + INTERVAL '2 days', @roomCode)
        ON CONFLICT (id) DO NOTHING
      '''),
      parameters: {
        'id': seed.callId,
        'title': seed.callTitle,
        'hostName': seed.callHost,
        'roomCode': seed.roomCode,
      },
    );
  });
}

final _validIdPattern = RegExp(r'^[A-Za-z0-9_-]{1,64}$');

/// Parses and validates a PowerSync-shaped `{"crud": [...]}` JSON payload.
List<SyncBatchEntry> parseSyncBatch(Object? payload) {
  if (payload is! Map) {
    throw const SyncBatchValidationException('invalid_batch', 'Body must be a JSON object.');
  }
  final crud = payload['crud'];
  if (crud is! List || crud.isEmpty || crud.length > 50) {
    throw const SyncBatchValidationException(
      'invalid_batch',
      'Field "crud" must contain 1 to 50 operations.',
    );
  }
  return [for (final raw in crud) _parseEntry(raw)];
}

SyncBatchEntry _parseEntry(Object? raw) {
  if (raw is! Map) {
    throw const SyncBatchValidationException('invalid_batch', 'Each crud item must be an object.');
  }
  final op = switch (raw['op']?.toString().trim().toUpperCase()) {
    'PUT' => SyncCrudOp.put,
    'PATCH' => SyncCrudOp.patch,
    'DELETE' => SyncCrudOp.delete,
    _ => throw const SyncBatchValidationException('invalid_op', 'Unsupported crud op.'),
  };
  final table = raw['table']?.toString().trim() ?? '';
  if (table != 'demo_posts') {
    throw SyncBatchValidationException('unsupported_table', 'Unsupported table "$table".');
  }
  final id = raw['id']?.toString() ?? '';
  if (!_validIdPattern.hasMatch(id)) {
    throw const SyncBatchValidationException('invalid_id', 'Invalid row id.');
  }
  if (op == .delete) {
    return SyncBatchEntry(op: op, table: table, id: id);
  }

  final rawOpData = raw['opData'];
  if (rawOpData is! Map) {
    throw const SyncBatchValidationException('invalid_fields', 'Field "opData" must be an object.');
  }
  final spaceName = _optionalField(
    rawOpData['spaceName'] ?? rawOpData['space_name'],
    fieldName: 'spaceName',
    maxLen: 80,
  );
  final title = _optionalField(rawOpData['title'], fieldName: 'title', maxLen: 140);
  final body = _optionalField(rawOpData['body'], fieldName: 'body', maxLen: 2000);
  final authorId = _optionalAuthorId(rawOpData['authorId'] ?? rawOpData['author_id']);

  if (op == .put && (spaceName == null || title == null || body == null)) {
    throw const SyncBatchValidationException(
      'invalid_fields',
      'PUT requires spaceName, title, and body.',
    );
  }
  if (op == .patch && spaceName == null && title == null && body == null) {
    throw const SyncBatchValidationException(
      'invalid_fields',
      'PATCH requires at least one updatable field.',
    );
  }
  return SyncBatchEntry(
    op: op,
    table: table,
    id: id,
    spaceName: spaceName,
    title: title,
    body: body,
    authorId: authorId,
  );
}

String? _optionalField(Object? value, {required String fieldName, required int maxLen}) {
  if (value == null) return null;
  if (value is! String) {
    throw SyncBatchValidationException('invalid_fields', 'Field "$fieldName" must be text.');
  }
  final trimmed = value.trim();
  if (trimmed.isEmpty || trimmed.runes.length > maxLen) {
    throw SyncBatchValidationException(
      'invalid_fields',
      'Field "$fieldName" must be 1..$maxLen characters.',
    );
  }
  if (trimmed.runes.any((r) => r < 32 && r != 10 && r != 9)) {
    throw SyncBatchValidationException(
      'invalid_fields',
      'Field "$fieldName" contains invalid control characters.',
    );
  }
  return trimmed;
}

String? _optionalAuthorId(Object? value) {
  if (value == null) return null;
  if (value is! String || !_validIdPattern.hasMatch(value)) {
    throw const SyncBatchValidationException('invalid_fields', 'Invalid authorId.');
  }
  return value;
}

/// Query runner abstraction so unit tests can exercise [applySyncBatchWithRunner]
/// without requiring a live Postgres socket.
typedef SyncBatchQueryRunner = Future<bool> Function(String sql, Map<String, Object?> parameters);

/// Applies validated [entries] transactionally inside [flavor]'s isolated DB.
Future<List<String>> applySyncBatch(pg.Pool<void> pool, String flavor, List<SyncBatchEntry> entries) =>
    pool.runTx(
      (tx) => applySyncBatchWithRunner(
        (sql, parameters) async =>
            (await tx.execute(pg.Sql.named(sql), parameters: parameters)).isNotEmpty,
        flavor,
        entries,
      ),
    );

/// Applies validated [entries] via [runQuery] inside a transaction boundary.
Future<List<String>> applySyncBatchWithRunner(
  SyncBatchQueryRunner runQuery,
  String flavor,
  List<SyncBatchEntry> entries,
) async {
  final defaultAuthorId = tenantSeedForFlavor(flavor).personaId;
  final ids = <String>[];
  for (final entry in entries) {
    if (entry.op == .delete) {
      await runQuery('DELETE FROM demo_posts WHERE id = @id', {'id': entry.id});
      ids.add(entry.id);
      continue;
    }

    final resolvedAuthorId = entry.authorId ?? defaultAuthorId;
    if (entry.op == .put) {
      await _requireAuthorExists(runQuery, resolvedAuthorId);
      await runQuery(
        '''
            INSERT INTO demo_posts (id, author_id, space_name, title, body)
            VALUES (@id, @authorId, @spaceName, @title, @body)
            ON CONFLICT (id) DO UPDATE SET
              author_id = EXCLUDED.author_id,
              space_name = EXCLUDED.space_name,
              title = EXCLUDED.title,
              body = EXCLUDED.body
          ''',
        {
          'id': entry.id,
          'authorId': resolvedAuthorId,
          'spaceName': entry.spaceName,
          'title': entry.title,
          'body': entry.body,
        },
      );
    } else {
      await runQuery(
        '''
            UPDATE demo_posts
            SET
              space_name = COALESCE(@spaceName, space_name),
              title = COALESCE(@title, title),
              body = COALESCE(@body, body)
            WHERE id = @id
          ''',
        {'id': entry.id, 'spaceName': entry.spaceName, 'title': entry.title, 'body': entry.body},
      );
    }
    ids.add(entry.id);
  }
  return ids;
}

Future<void> _requireAuthorExists(SyncBatchQueryRunner runQuery, String authorId) async {
  final exists = await runQuery('SELECT 1 FROM demo_personas WHERE id = @id LIMIT 1', {
    'id': authorId,
  });
  if (!exists) {
    throw SyncBatchValidationException('unknown_author', 'Unknown authorId "$authorId".');
  }
}

/// PowerSync-shaped transactional batch upload route (`POST /api/v1/sync/batch`).
class SyncBatchRoute extends Route {
  /// Creates a [SyncBatchRoute] backed by [config] and [pool].
  SyncBatchRoute(this.config, this.pool) : super(methods: const {.post});

  /// Active tenant runtime configuration.
  final AppRuntimeConfig config;

  /// Isolated tenant Postgres connection pool.
  final pg.Pool<void> pool;

  @override
  FutureOr<Result> handleCall(Session session, Request request) async {
    final raw = await request.readAsString();
    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } on FormatException {
      return _jsonResponse(400, {'error': 'invalid_json', 'message': 'Malformed JSON body.'});
    }

    try {
      final entries = parseSyncBatch(decoded);
      final ids = await applySyncBatch(pool, config.flavor, entries);
      return _jsonResponse(200, {'ok': true, 'applied': ids.length, 'ids': ids});
    } on SyncBatchValidationException catch (error) {
      return _jsonResponse(400, {'error': error.code, 'message': error.message});
    }
  }
}

Response _jsonResponse(int status, Object payload) => Response(
  status,
  headers: Headers.fromMap({
    'cache-control': ['private, no-store'],
  }),
  body: Body.fromString(jsonEncode(payload), mimeType: MimeType.json),
);
