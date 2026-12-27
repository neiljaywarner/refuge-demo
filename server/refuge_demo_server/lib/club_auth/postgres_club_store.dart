import 'package:postgres/postgres.dart' as pg;

import 'club_store.dart';
import 'postgres_safety_store.dart';
import 'safety_store.dart';

/// Creates tables idempotently.
Future<void> ensureClubAuthSchema(pg.Pool<void> pool) async {
  await pool.execute(
    pg.Sql.named('''
    CREATE TABLE IF NOT EXISTS club_members (
      club_id TEXT,
      uid TEXT,
      display_name TEXT NOT NULL,
      role TEXT NOT NULL CHECK (role IN ('organizer','moderator','member')),
      joined_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
      PRIMARY KEY (club_id, uid)
    )
  '''),
  );

  await pool.execute(
    pg.Sql.named('''
    CREATE TABLE IF NOT EXISTS club_invites (
      id TEXT PRIMARY KEY,
      club_id TEXT NOT NULL,
      code_hash TEXT NOT NULL UNIQUE,
      created_by TEXT NOT NULL,
      max_uses INTEGER NOT NULL,
      uses_count INTEGER NOT NULL DEFAULT 0,
      expires_at TIMESTAMPTZ NOT NULL,
      revoked_at TIMESTAMPTZ,
      created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
    )
  '''),
  );
}

/// A PostgreSQL implementation of [ClubStore].
final class PostgresClubStore implements ClubStore {
  /// The database connection pool.
  final pg.Pool<void> pool;

  /// The identifier for the club this store manages.
  final String clubId;

  /// Creates a [PostgresClubStore].
  PostgresClubStore(this.pool, {this.clubId = 'kpop-club'});

  @override
  Future<ClubMember?> member(String uid) => _find(pool, uid);

  Future<ClubMember?> _find(pg.Session db, String uid) async {
    final result = await db.execute(
      pg.Sql.named(
        'SELECT uid, display_name, role FROM club_members '
        'WHERE club_id = @club_id AND uid = @uid',
      ),
      parameters: {'club_id': clubId, 'uid': uid},
    );

    if (result.isEmpty) return null;

    final row = result.first;
    return ClubMember(
      uid: row[0] as String,
      displayName: row[1] as String,
      role: ClubRole.values.byName(row[2] as String),
    );
  }

  @override
  Future<List<ClubMember>> members() async {
    final result = await pool.execute(
      pg.Sql.named(
        'SELECT uid, display_name, role FROM club_members WHERE club_id = @club_id '
        'ORDER BY joined_at, uid',
      ),
      parameters: {'club_id': clubId},
    );

    return result
        .map(
          (row) => ClubMember(
            uid: row[0] as String,
            displayName: row[1] as String,
            role: ClubRole.values.byName(row[2] as String),
          ),
        )
        .toList();
  }

  @override
  Future<ClubMember> addMember(ClubMember member) => _insert(pool, member);

  @override
  Future<ClubMember?> claimFirstOrganizer(ClubMember member) async => await pool.runTx((tx) async {
    await tx.execute(
      pg.Sql.named('SELECT pg_advisory_xact_lock(hashtext(@club))'),
      parameters: {'club': clubId},
    );

    final existing = await _find(tx, member.uid);
    if (existing != null) return existing;

    final count = await tx.execute(
      pg.Sql.named('SELECT COUNT(*) FROM club_members WHERE club_id = @club_id'),
      parameters: {'club_id': clubId},
    );
    if ((count.first[0] as int) > 0) return null;
    return _insert(tx, member);
  });

  Future<ClubMember> _insert(pg.Session db, ClubMember member) async {
    await db.execute(
      pg.Sql.named('''
        INSERT INTO club_members (club_id, uid, display_name, role)
        VALUES (@club_id, @uid, @display_name, @role)
        ON CONFLICT (club_id, uid) DO NOTHING
      '''),
      parameters: {
        'club_id': clubId,
        'uid': member.uid,
        'display_name': member.displayName,
        'role': member.role.name,
      },
    );
    return (await _find(db, member.uid))!;
  }

  @override
  Future<void> createInvite(ClubInvite invite, {AuditRecord? audit}) async =>
      pool.runTx((tx) async {
        await tx.execute(
          pg.Sql.named('''
        INSERT INTO club_invites (
          id, club_id, code_hash, created_by, max_uses, expires_at
        ) VALUES (
          @id, @club_id, @code_hash, @created_by, @max_uses, @expires_at
        )
      '''),
          parameters: {
            'id': invite.id,
            'club_id': clubId,
            'code_hash': invite.codeHash,
            'created_by': invite.createdBy,
            'max_uses': invite.maxUses,
            'expires_at': invite.expiresAt,
          },
        );
        if (audit != null) await insertClubAudit(tx, clubId, audit);
      });

  @override
  Future<List<ClubInvite>> invites() async {
    final result = await pool.execute(
      pg.Sql.named(
        'SELECT id, code_hash, created_by, max_uses, uses_count, '
        'expires_at, revoked_at FROM club_invites WHERE club_id = @club_id',
      ),
      parameters: {'club_id': clubId},
    );

    return result
        .map(
          (row) => ClubInvite(
            id: row[0] as String,
            codeHash: row[1] as String,
            createdBy: row[2] as String,
            maxUses: row[3] as int,
            usesCount: row[4] as int,
            expiresAt: row[5] as DateTime,
            revokedAt: row[6] as DateTime?,
          ),
        )
        .toList();
  }

  @override
  Future<bool> revokeInvite(String id, DateTime now, {AuditRecord? audit}) async =>
      pool.runTx((tx) async {
        final result = await tx.execute(
          pg.Sql.named('''
        UPDATE club_invites
        SET revoked_at = COALESCE(revoked_at, @now)
        WHERE id = @id AND club_id = @club_id
      '''),
          parameters: {'id': id, 'now': now, 'club_id': clubId},
        );
        if (result.affectedRows == 0) return false;
        if (audit != null) await insertClubAudit(tx, clubId, audit);
        return true;
      });

  @override
  Future<ClubMember?> redeemInvite(
    String codeHash,
    ClubMember member,
    DateTime now, {
    AuditRecord? audit,
  }) async => await pool.runTx((tx) async {
    await tx.execute(
      pg.Sql.named('SELECT pg_advisory_xact_lock(hashtext(@club))'),
      parameters: {'club': clubId},
    );

    final existing = await _find(tx, member.uid);
    if (existing != null) return existing;

    final inviteResult = await tx.execute(
      pg.Sql.named('''
          UPDATE club_invites
          SET uses_count = uses_count + 1
          WHERE club_id = @club_id
            AND code_hash = @code_hash
            AND revoked_at IS NULL
            AND expires_at > @now
            AND uses_count < max_uses
          RETURNING id
        '''),
      parameters: {'club_id': clubId, 'code_hash': codeHash, 'now': now},
    );

    if (inviteResult.isEmpty) return null;

    final added = await _insert(tx, member);
    if (audit != null) await insertClubAudit(tx, clubId, audit);
    return added;
  });

  @override
  Future<MemberChange> setRole(String uid, ClubRole role, {AuditRecord? audit}) async =>
      await pool.runTx((tx) async {
        await tx.execute(
          pg.Sql.named('SELECT pg_advisory_xact_lock(hashtext(@club))'),
          parameters: {'club': clubId},
        );

        final current = await _find(tx, uid);
        if (current == null) return MemberChange.notFound;

        if (current.role == ClubRole.organizer && role != ClubRole.organizer) {
          final orgCount = await tx.execute(
            pg.Sql.named('''
            SELECT COUNT(*) FROM club_members
            WHERE club_id = @club_id AND role = 'organizer'
          '''),
            parameters: {'club_id': clubId},
          );
          if ((orgCount.first[0] as int) <= 1) return MemberChange.lastOrganizer;
        }

        await tx.execute(
          pg.Sql.named('''
          UPDATE club_members
          SET role = @role
          WHERE club_id = @club_id AND uid = @uid
        '''),
          parameters: {'role': role.name, 'club_id': clubId, 'uid': uid},
        );
        if (audit != null) await insertClubAudit(tx, clubId, audit);
        return MemberChange.ok;
      });

  @override
  Future<MemberChange> removeMember(String uid, {AuditRecord? audit}) async =>
      await pool.runTx((tx) async {
        await tx.execute(
          pg.Sql.named('SELECT pg_advisory_xact_lock(hashtext(@club))'),
          parameters: {'club': clubId},
        );

        final current = await _find(tx, uid);
        if (current == null) return MemberChange.notFound;

        if (current.role == ClubRole.organizer) {
          final orgCount = await tx.execute(
            pg.Sql.named('''
            SELECT COUNT(*) FROM club_members
            WHERE club_id = @club_id AND role = 'organizer'
          '''),
            parameters: {'club_id': clubId},
          );
          if ((orgCount.first[0] as int) <= 1) return MemberChange.lastOrganizer;
        }

        await tx.execute(
          pg.Sql.named('''
          DELETE FROM club_members
          WHERE club_id = @club_id AND uid = @uid
        '''),
          parameters: {'club_id': clubId, 'uid': uid},
        );
        if (audit != null) await insertClubAudit(tx, clubId, audit);
        return MemberChange.ok;
      });
}
