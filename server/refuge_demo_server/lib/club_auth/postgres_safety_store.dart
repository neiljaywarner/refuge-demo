import 'package:postgres/postgres.dart' as pg;

import 'safety_store.dart';

/// Creates the safety tables idempotently.
Future<void> ensureClubSafetySchema(pg.Pool<void> pool) async {
  await pool.execute(
    pg.Sql.named(r'''CREATE TABLE IF NOT EXISTS club_content (
        id TEXT PRIMARY KEY,
        club_id TEXT NOT NULL,
        author_uid TEXT NOT NULL,
        body TEXT NOT NULL,
        created_at TIMESTAMPTZ NOT NULL,
        to_uid TEXT,
        reply_to TEXT,
        blurred BOOLEAN NOT NULL DEFAULT FALSE,
        hidden BOOLEAN NOT NULL DEFAULT FALSE
      );'''),
  );

  await pool.execute(
    pg.Sql.named(r'''CREATE TABLE IF NOT EXISTS club_reports (
        club_id TEXT,
        content_id TEXT,
        reporter_uid TEXT,
        reason TEXT NOT NULL,
        created_at TIMESTAMPTZ NOT NULL,
        PRIMARY KEY (club_id, content_id, reporter_uid)
      );'''),
  );

  await pool.execute(
    pg.Sql.named(r'''CREATE TABLE IF NOT EXISTS club_mutes (
        club_id TEXT,
        uid TEXT,
        until_at TIMESTAMPTZ,
        PRIMARY KEY (club_id, uid)
      );'''),
  );

  await pool.execute(
    pg.Sql.named(r'''CREATE TABLE IF NOT EXISTS club_settings (
        club_id TEXT PRIMARY KEY,
        paused BOOLEAN NOT NULL DEFAULT FALSE,
        dm_enabled BOOLEAN NOT NULL DEFAULT FALSE
      );'''),
  );

  await pool.execute(
    pg.Sql.named(r'''CREATE TABLE IF NOT EXISTS club_dm_optin (
        club_id TEXT,
        uid TEXT,
        PRIMARY KEY (club_id, uid)
      );'''),
  );

  await pool.execute(
    pg.Sql.named(r'''CREATE TABLE IF NOT EXISTS club_audit (
        seq BIGSERIAL PRIMARY KEY,
        club_id TEXT NOT NULL,
        actor_uid TEXT NOT NULL,
        action TEXT NOT NULL,
        target TEXT NOT NULL,
        at TIMESTAMPTZ NOT NULL,
        reason TEXT
      );'''),
  );

  await pool.execute(
    pg.Sql.named(r'''CREATE OR REPLACE FUNCTION club_audit_append_only()
      RETURNS trigger AS $$
      BEGIN
        RAISE EXCEPTION 'club_audit is append-only';
      END;
      $$ LANGUAGE plpgsql;'''),
  );

  await pool.execute(
    pg.Sql.named(r'''DROP TRIGGER IF EXISTS club_audit_no_change ON club_audit;'''),
  );

  await pool.execute(
    pg.Sql.named(r'''CREATE TRIGGER club_audit_no_change
      BEFORE UPDATE OR DELETE OR TRUNCATE ON club_audit
      FOR EACH STATEMENT EXECUTE FUNCTION club_audit_append_only();'''),
  );
}

/// A Postgres implementation of [SafetyStore].
final class PostgresSafetyStore implements SafetyStore {
  /// The database connection pool.
  final pg.Pool<void> pool;

  /// The specific club identifier.
  final String clubId;

  /// Creates a [PostgresSafetyStore].
  PostgresSafetyStore(this.pool, {this.clubId = 'kpop-club'});

  @override
  Future<void> addContent(ClubContent content) async {
    await pool.execute(
      pg.Sql.named(r'''INSERT INTO club_content (
          id, club_id, author_uid, body, created_at, to_uid, reply_to,
          blurred, hidden
        ) VALUES (@id, @club_id, @author_uid, @body, @created_at, @to_uid,
          @reply_to, @blurred, @hidden)'''),
      parameters: {
        'id': content.id,
        'club_id': clubId,
        'author_uid': content.authorUid,
        'body': content.text,
        'created_at': content.createdAt,
        'to_uid': content.toUid,
        'reply_to': content.replyTo,
        'blurred': content.blurred,
        'hidden': content.hidden,
      },
    );
  }

  @override
  Future<ClubContent?> content(String id) async {
    final result = await pool.execute(
      pg.Sql.named(r'''SELECT id, author_uid, body, created_at, to_uid, reply_to,
          blurred, hidden FROM club_content
          WHERE id = @id AND club_id = @club_id LIMIT 1'''),
      parameters: {'id': id, 'club_id': clubId},
    );

    if (result.isEmpty) return null;

    final row = result.first;
    return ClubContent(
      id: row[0] as String,
      authorUid: row[1] as String,
      text: row[2] as String,
      createdAt: row[3] as DateTime,
      toUid: row[4] as String?,
      replyTo: row[5] as String?,
      blurred: row[6] as bool,
      hidden: row[7] as bool,
    );
  }

  @override
  Future<List<ClubContent>> posts() async {
    final result = await pool.execute(
      pg.Sql.named(r'''SELECT id, author_uid, body, created_at, to_uid, reply_to,
          blurred, hidden FROM club_content
          WHERE club_id = @club_id AND to_uid IS NULL
          ORDER BY created_at ASC'''),
      parameters: {'club_id': clubId},
    );

    return result
        .map(
          (row) => ClubContent(
            id: row[0] as String,
            authorUid: row[1] as String,
            text: row[2] as String,
            createdAt: row[3] as DateTime,
            toUid: row[4] as String?,
            replyTo: row[5] as String?,
            blurred: row[6] as bool,
            hidden: row[7] as bool,
          ),
        )
        .toList();
  }

  @override
  Future<List<ClubContent>> messagesFor(String uid) async {
    final result = await pool.execute(
      pg.Sql.named(r'''SELECT id, author_uid, body, created_at, to_uid, reply_to,
          blurred, hidden FROM club_content
          WHERE club_id = @club_id AND (author_uid = @uid OR to_uid = @uid)
          ORDER BY created_at ASC'''),
      parameters: {'club_id': clubId, 'uid': uid},
    );

    return result
        .map(
          (row) => ClubContent(
            id: row[0] as String,
            authorUid: row[1] as String,
            text: row[2] as String,
            createdAt: row[3] as DateTime,
            toUid: row[4] as String?,
            replyTo: row[5] as String?,
            blurred: row[6] as bool,
            hidden: row[7] as bool,
          ),
        )
        .toList();
  }

  @override
  Future<void> addReport(ContentReport report, AuditRecord audit) async {
    await pool.runTx((tx) async {
      final result = await tx.execute(
        pg.Sql.named(r'''INSERT INTO club_reports (club_id, content_id, reporter_uid,
            reason, created_at) VALUES (@club_id, @content_id, @reporter_uid,
            @reason, @created_at) ON CONFLICT DO NOTHING'''),
        parameters: {
          'club_id': clubId,
          'content_id': report.contentId,
          'reporter_uid': report.reporterUid,
          'reason': report.reason,
          'created_at': report.createdAt,
        },
      );

      if (result.affectedRows > 0) {
        await _audit(tx, audit);
      }
    });
  }

  @override
  Future<List<ContentReport>> reports() async {
    final result = await pool.execute(
      pg.Sql.named(r'''SELECT content_id, reporter_uid, reason, created_at
          FROM club_reports WHERE club_id = @club_id
          ORDER BY created_at ASC'''),
      parameters: {'club_id': clubId},
    );

    return result
        .map(
          (row) => ContentReport(
            contentId: row[0] as String,
            reporterUid: row[1] as String,
            reason: row[2] as String,
            createdAt: row[3] as DateTime,
          ),
        )
        .toList();
  }

  @override
  Future<void> hide(String contentId, AuditRecord audit) async {
    await pool.runTx((tx) async {
      await tx.execute(
        pg.Sql.named(r'''UPDATE club_content SET hidden = TRUE
            WHERE id = @id AND club_id = @club_id'''),
        parameters: {'id': contentId, 'club_id': clubId},
      );
      await tx.execute(
        pg.Sql.named(r'''DELETE FROM club_reports WHERE club_id = @club_id
            AND content_id = @content_id'''),
        parameters: {'club_id': clubId, 'content_id': contentId},
      );
      await _audit(tx, audit);
    });
  }

  @override
  Future<void> blur(String contentId, AuditRecord audit) async {
    await pool.runTx((tx) async {
      await tx.execute(
        pg.Sql.named(r'''UPDATE club_content SET blurred = TRUE
            WHERE id = @id AND club_id = @club_id'''),
        parameters: {'id': contentId, 'club_id': clubId},
      );
      await tx.execute(
        pg.Sql.named(r'''DELETE FROM club_reports WHERE club_id = @club_id
            AND content_id = @content_id'''),
        parameters: {'club_id': clubId, 'content_id': contentId},
      );
      await _audit(tx, audit);
    });
  }

  @override
  Future<void> dismiss(String contentId, AuditRecord audit) async {
    await pool.runTx((tx) async {
      await tx.execute(
        pg.Sql.named(r'''DELETE FROM club_reports WHERE club_id = @club_id
            AND content_id = @content_id'''),
        parameters: {'club_id': clubId, 'content_id': contentId},
      );
      await _audit(tx, audit);
    });
  }

  @override
  Future<void> mute(String uid, DateTime? until, AuditRecord audit) async {
    await pool.runTx((tx) async {
      await tx.execute(
        pg.Sql.named(r'''INSERT INTO club_mutes (club_id, uid, until_at)
            VALUES (@club_id, @uid, @until)
            ON CONFLICT (club_id, uid) DO UPDATE SET until_at = @until'''),
        parameters: {'club_id': clubId, 'uid': uid, 'until': until},
      );
      await _audit(tx, audit);
    });
  }

  @override
  Future<void> unmute(String uid, AuditRecord audit) async {
    await pool.runTx((tx) async {
      await tx.execute(
        pg.Sql.named(r'''DELETE FROM club_mutes WHERE club_id = @club_id AND uid = @uid'''),
        parameters: {'club_id': clubId, 'uid': uid},
      );
      await _audit(tx, audit);
    });
  }

  @override
  Future<bool> isMuted(String uid, DateTime now) async {
    final result = await pool.execute(
      pg.Sql.named(r'''SELECT 1 FROM club_mutes
          WHERE club_id = @club_id AND uid = @uid
          AND (until_at IS NULL OR until_at > @now)'''),
      parameters: {'club_id': clubId, 'uid': uid, 'now': now},
    );
    return result.isNotEmpty;
  }

  @override
  Future<bool> paused() async {
    final result = await pool.execute(
      pg.Sql.named(r'''SELECT paused FROM club_settings WHERE club_id = @club_id'''),
      parameters: {'club_id': clubId},
    );
    if (result.isEmpty) return false;
    return result.first[0] as bool;
  }

  @override
  Future<void> setPaused(bool value, AuditRecord audit) async {
    await pool.runTx((tx) async {
      await tx.execute(
        pg.Sql.named(r'''INSERT INTO club_settings (club_id, paused)
            VALUES (@club_id, @paused)
            ON CONFLICT (club_id) DO UPDATE SET paused = @paused'''),
        parameters: {'club_id': clubId, 'paused': value},
      );
      await _audit(tx, audit);
    });
  }

  @override
  Future<bool> dmEnabled() async {
    final result = await pool.execute(
      pg.Sql.named(r'''SELECT dm_enabled FROM club_settings WHERE club_id = @club_id'''),
      parameters: {'club_id': clubId},
    );
    if (result.isEmpty) return false;
    return result.first[0] as bool;
  }

  @override
  Future<void> setDmEnabled(bool value, AuditRecord audit) async {
    await pool.runTx((tx) async {
      await tx.execute(
        pg.Sql.named(r'''INSERT INTO club_settings (club_id, dm_enabled)
            VALUES (@club_id, @dm_enabled)
            ON CONFLICT (club_id) DO UPDATE SET dm_enabled = @dm_enabled'''),
        parameters: {'club_id': clubId, 'dm_enabled': value},
      );
      await _audit(tx, audit);
    });
  }

  @override
  Future<bool> dmOptIn(String uid) async {
    final result = await pool.execute(
      pg.Sql.named(r'''SELECT 1 FROM club_dm_optin WHERE club_id = @club_id
          AND uid = @uid'''),
      parameters: {'club_id': clubId, 'uid': uid},
    );
    return result.isNotEmpty;
  }

  @override
  Future<void> setDmOptIn(String uid, bool value, AuditRecord audit) async {
    await pool.runTx((tx) async {
      if (value) {
        await tx.execute(
          pg.Sql.named(r'''INSERT INTO club_dm_optin (club_id, uid)
              VALUES (@club_id, @uid) ON CONFLICT DO NOTHING'''),
          parameters: {'club_id': clubId, 'uid': uid},
        );
      } else {
        await tx.execute(
          pg.Sql.named(r'''DELETE FROM club_dm_optin WHERE club_id = @club_id
              AND uid = @uid'''),
          parameters: {'club_id': clubId, 'uid': uid},
        );
      }
      await _audit(tx, audit);
    });
  }

  @override
  Future<void> record(AuditRecord audit) async {
    await pool.execute(
      pg.Sql.named(r'''INSERT INTO club_audit (club_id, actor_uid, action, target, at, reason)
        VALUES (@club_id, @actor_uid, @action, @target, @at, @reason)'''),
      parameters: {
        'club_id': clubId,
        'actor_uid': audit.actorUid,
        'action': audit.action,
        'target': audit.target,
        'at': audit.at,
        'reason': audit.reason,
      },
    );
  }

  @override
  Future<List<AuditRecord>> auditLog() async {
    final result = await pool.execute(
      pg.Sql.named(r'''SELECT actor_uid, action, target, at, reason
        FROM club_audit WHERE club_id = @club_id
        ORDER BY seq ASC'''),
      parameters: {'club_id': clubId},
    );

    return result
        .map(
          (row) => AuditRecord(
            actorUid: row[0] as String,
            action: row[1] as String,
            target: row[2] as String,
            at: row[3] as DateTime,
            reason: row[4] as String?,
          ),
        )
        .toList();
  }

  /// Internal helper to write an audit record to the current session.
  Future<void> _audit(pg.Session db, AuditRecord a) async {
    await db.execute(
      pg.Sql.named(r'''INSERT INTO club_audit (club_id, actor_uid, action, target, at, reason)
        VALUES (@club_id, @actor_uid, @action, @target, @at, @reason)'''),
      parameters: {
        'club_id': clubId,
        'actor_uid': a.actorUid,
        'action': a.action,
        'target': a.target,
        'at': a.at,
        'reason': a.reason,
      },
    );
  }
}
