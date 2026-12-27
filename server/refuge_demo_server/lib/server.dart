import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:postgres/postgres.dart' as pg;
import 'package:serverpod/protocol.dart' as sp_protocol;
import 'package:serverpod/serverpod.dart';

import 'club_auth/club_auth_route.dart';
import 'club_auth/club_auth_service.dart';
import 'club_auth/firebase_token_verifier.dart';
import 'club_auth/postgres_club_store.dart';
import 'club_auth/postgres_safety_store.dart';
import 'club_slots.dart';
import 'sync_batch.dart';

/// Minimal [DatabaseSerializationManager] used while explicit REST/HTTP routes
/// carry the walking-skeleton traffic without generated `.spy.yaml` models.
class DemoProtocol extends DatabaseSerializationManager {
  @override
  Table<dynamic>? getTableForType(Type t) => null;

  @override
  List<sp_protocol.TableDefinition> getTargetTableDefinitions() => const [];

  @override
  String getModuleName() => 'refuge_demo_server';

  @override
  String? getClassNameForObject(Object? data) => null;

  @override
  dynamic deserializeByClassName(Map<String, dynamic> data) => null;

  @override
  T deserialize<T>(dynamic data, [Type? t]) =>
      throw UnimplementedError('Direct protocol deserialization is unused.');
}

/// Minimal [EndpointDispatch] satisfying [Serverpod] initialization while
/// HTTP `/status` and `/api/v1/*` routes serve the demo SPA clients.
class DemoEndpoints extends EndpointDispatch {
  @override
  void initializeEndpoints(Server server) {}
}

/// Runtime settings injected strictly via environment variables on the VPS
/// (`/opt/refuge-demo/.env`), keeping secrets completely outside git.
class AppRuntimeConfig {
  /// Reads environment configuration injected by Docker Compose.
  factory AppRuntimeConfig.fromEnv() {
    final env = Platform.environment;
    final flavor = env['APP_FLAVOR'] ?? 'demo';
    return AppRuntimeConfig(
      flavor: flavor,
      displayName: env['APP_DISPLAY_NAME'] ?? 'Refuge Demo',
      dbHost: env['SERVERPOD_DATABASE_HOST'] ?? 'postgres',
      dbPort: int.tryParse(env['SERVERPOD_DATABASE_PORT'] ?? '5432') ?? 5432,
      dbName: env['SERVERPOD_DATABASE_NAME'] ?? 'refuge_demo',
      dbUser: env['SERVERPOD_DATABASE_USER'] ?? 'refuge_demo_user',
      dbPassword: env['SERVERPOD_DATABASE_PASSWORD'] ?? '',
      features: .fromEnv(flavor, env['TENANT_FEATURES']),
    );
  }

  /// Creates an explicit [AppRuntimeConfig].
  const AppRuntimeConfig({
    required this.flavor,
    required this.displayName,
    required this.dbHost,
    required this.dbPort,
    required this.dbName,
    required this.dbUser,
    required this.dbPassword,
    this.features = const ServerFeatureConfig(),
  });

  /// Active app flavor (`demo` or `bemademo`).
  final String flavor;

  /// Human-readable display title shown on `/status` and API snapshots.
  final String displayName;

  /// Internal Docker Postgres service host name.
  final String dbHost;

  /// Internal Postgres TCP port.
  final int dbPort;

  /// Database owned exclusively by this app's login role.
  final String dbName;

  /// Least-privilege non-superuser Postgres role for this container.
  final String dbUser;

  /// Database password injected via server environment.
  final String dbPassword;

  /// Per-tenant capability switches controlling UI, HTTP routes, and sync tables.
  final ServerFeatureConfig features;

  /// Opens a bounded connection pool to this container's isolated database.
  pg.Pool<void> openPool() => pg.Pool.withEndpoints(
    [
      pg.Endpoint(
        host: dbHost,
        port: dbPort,
        database: dbName,
        username: dbUser,
        password: dbPassword,
      ),
    ],
    // WHY: Keep maxConnectionCount modest (10) per container on an 8 GB VPS
    // and disable SSL only across the isolated internal Docker `db_net` bridge.
    settings: const pg.PoolSettings(maxConnectionCount: 10, sslMode: .disable),
  );
}

/// Creates schema tables and indexes idempotently inside the active database.
Future<void> ensureDemoSchema(pg.Pool<void> pool) async {
  await pool.execute('''
    CREATE TABLE IF NOT EXISTS demo_personas (
      id TEXT PRIMARY KEY,
      handle TEXT NOT NULL UNIQUE,
      display_name TEXT NOT NULL,
      role_label TEXT NOT NULL,
      avatar_color TEXT NOT NULL,
      bio TEXT NOT NULL,
      created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
    );
  ''');

  await pool.execute('''
    CREATE TABLE IF NOT EXISTS demo_posts (
      id TEXT PRIMARY KEY,
      author_id TEXT NOT NULL REFERENCES demo_personas(id) ON DELETE CASCADE,
      space_name TEXT NOT NULL,
      title TEXT NOT NULL,
      body TEXT NOT NULL,
      created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
    );
  ''');

  // WHY: Index foreign keys and feed ordering columns so resets, deletes, and
  // descending timeline queries never fall back to sequential scans.
  await pool.execute('''
    CREATE INDEX IF NOT EXISTS idx_demo_posts_author_id
      ON demo_posts(author_id);
  ''');

  await pool.execute('''
    CREATE INDEX IF NOT EXISTS idx_demo_posts_created_at
      ON demo_posts(created_at DESC);
  ''');

  await pool.execute('''
    CREATE TABLE IF NOT EXISTS demo_calls (
      id TEXT PRIMARY KEY,
      title TEXT NOT NULL,
      host_name TEXT NOT NULL,
      starts_at TIMESTAMPTZ NOT NULL,
      room_code TEXT NOT NULL
    );
  ''');
}

/// Health and database-isolation verification route (`GET /status`).
///
/// Queries Postgres directly for `current_database()` and `current_user` so
/// smoke tests prove each Serverpod container reaches only its own database.
class StatusRoute extends Route {
  /// Creates a [StatusRoute] backed by [config] and [pool].
  StatusRoute(this.config, this.pool) : super(methods: const {.get});

  /// Active app configuration.
  final AppRuntimeConfig config;

  /// Database connection pool.
  final pg.Pool<void> pool;

  @override
  FutureOr<Result> handleCall(Session session, Request request) async {
    final result = await pool.execute('SELECT current_database(), current_user;');
    final row = result.first;
    final payload = <String, Object?>{
      'status': 'ok',
      'flavor': config.flavor,
      'displayName': config.displayName,
      'database': row[0]?.toString(),
      'dbUser': row[1]?.toString(),
      'features': config.features.toJson(),
      'syncTables': config.features.syncTables,
      'timestamp': DateTime.now().toUtc().toIso8601String(),
    };
    return Response.ok(body: Body.fromString(jsonEncode(payload), mimeType: MimeType.json));
  }
}

/// Read-only snapshot route returning personas, posts, and upcoming calls
/// (`GET /api/v1/snapshot`).
class SnapshotRoute extends Route {
  /// Creates a [SnapshotRoute] backed by [config] and [pool].
  SnapshotRoute(this.config, this.pool) : super(methods: const {.get});

  /// Active app configuration.
  final AppRuntimeConfig config;

  /// Database connection pool.
  final pg.Pool<void> pool;

  @override
  FutureOr<Result> handleCall(Session session, Request request) async {
    final personas = await pool.execute(
      'SELECT id, handle, display_name, role_label, avatar_color, bio '
      'FROM demo_personas ORDER BY id ASC;',
    );
    final posts = config.features.community
        ? await pool.execute('''
      SELECT p.id, p.author_id, a.display_name, a.handle, p.space_name, p.title, p.body, p.created_at
      FROM demo_posts p
      JOIN demo_personas a ON a.id = p.author_id
      ORDER BY p.created_at DESC;
    ''')
        : const <List<Object?>>[];
    final calls = config.features.calls
        ? await pool.execute(
            'SELECT id, title, host_name, starts_at, room_code '
            'FROM demo_calls ORDER BY starts_at ASC;',
          )
        : const <List<Object?>>[];
    final payload = <String, Object?>{
      'flavor': config.flavor,
      'displayName': config.displayName,
      'features': config.features.toJson(),
      'syncTables': config.features.syncTables,
      'personas': [
        for (final r in personas)
          {
            'id': r[0],
            'handle': r[1],
            'displayName': r[2],
            'roleLabel': r[3],
            'avatarColor': r[4],
            'bio': r[5],
          },
      ],
      'posts': [
        for (final r in posts)
          {
            'id': r[0],
            'authorId': r[1],
            'authorName': r[2],
            'authorHandle': r[3],
            'spaceName': r[4],
            'title': r[5],
            'body': r[6],
            'createdAt': (r[7] as DateTime?)?.toUtc().toIso8601String(),
          },
      ],
      'calls': [
        for (final r in calls)
          {
            'id': r[0],
            'title': r[1],
            'hostName': r[2],
            'startsAt': (r[3] as DateTime?)?.toUtc().toIso8601String(),
            'roomCode': r[4],
          },
      ],
    };
    return Response.ok(body: Body.fromString(jsonEncode(payload), mimeType: MimeType.json));
  }
}

/// Builds invite-only club auth, or returns null when no Firebase project is configured.
Future<ClubAuthService?> openClubAuth(pg.Pool<void> pool, Map<String, String> env) async {
  final projectId = env['FIREBASE_PROJECT_ID']?.trim() ?? '';
  if (projectId.isEmpty) return null;
  await ensureClubAuthSchema(pool);
  await ensureClubSafetySchema(pool);
  return ClubAuthService(
    verifier: FirebaseTokenVerifier(
      projectId: projectId,
      fetchCertificates: fetchGoogleCertificates,
    ),
    store: PostgresClubStore(pool),
    safety: PostgresSafetyStore(pool),
    bootstrapOrganizerEmail: env['CLUB_BOOTSTRAP_ORGANIZER_EMAIL'] ?? '',
    demoSelfServeBootstrap: clubDemoSelfServeEnabled(env['CLUB_DEMO_SELF_SERVE_BOOTSTRAP']),
    demoResetNotice: env['CLUB_DEMO_RESET_NOTICE'] ?? '',
  );
}

/// Serverpod inspects every `Authorization` header before a web route runs and, with no handler,
/// answers 500. Club routes verify Firebase ID tokens themselves, so no Serverpod identity is made.
Future<AuthenticationInfo?> ignoreServerpodAuth(Session session, String token) async => null;

/// Starts the Serverpod 4 monolith with isolated DB routes.
Future<void> run(List<String> args) async {
  final config = AppRuntimeConfig.fromEnv();
  final pool = config.openPool();
  await ensureDemoSchema(pool);
  await ensureTenantSeed(pool, config.flavor);
  if (config.features.clubs) await ensureClubSchema(pool);

  final clubAuth = await openClubAuth(pool, Platform.environment);

  final pod = Serverpod(
    args,
    DemoProtocol(),
    DemoEndpoints(),
    authenticationHandler: ignoreServerpodAuth,
  );
  pod.webServer.addRoute(StatusRoute(config, pool), '/status');
  pod.webServer.addRoute(SnapshotRoute(config, pool), '/api/v1/snapshot');
  pod.webServer.addRoute(SyncBatchRoute(config, pool), '/api/v1/sync/batch');
  pod.webServer.addRoute(
    config.features.clubs ? ClubApiRoute(pool) : FeatureDisabledRoute('clubs'),
    '/api/v1/clubs/**',
  );
  pod.webServer.addRoute(ClubAuthRoute(clubAuth), '/api/v1/club-auth/**');
  await pod.start();
}
