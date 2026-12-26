/// A post or a direct message in the club.
final class ClubContent {
  /// Creates a content record.
  const ClubContent({
    required this.id,
    required this.authorUid,
    required this.text,
    required this.createdAt,
    this.toUid,
    this.replyTo,
    this.blurred = false,
    this.hidden = false,
  });

  /// Stable id.
  final String id;

  /// Member who wrote it.
  final String authorUid;

  /// Plain text.
  final String text;

  /// UTC creation time.
  final DateTime createdAt;

  /// Recipient for a direct message; null for a post.
  final String? toUid;

  /// Parent post id for a comment.
  final String? replyTo;

  /// Marked as a spoiler.
  final bool blurred;

  /// Hidden or removed from member view.
  final bool hidden;
}

/// One waiting report.
final class ContentReport {
  /// Creates a report.
  const ContentReport({
    required this.contentId,
    required this.reporterUid,
    required this.reason,
    required this.createdAt,
  });

  /// Reported post or message.
  final String contentId;

  /// Member who reported it.
  final String reporterUid;

  /// One of spoiler, unkind, safety.
  final String reason;

  /// UTC time.
  final DateTime createdAt;
}

/// One append-only moderation record.
final class AuditRecord {
  /// Creates a record.
  const AuditRecord({
    required this.actorUid,
    required this.action,
    required this.target,
    required this.at,
    this.reason,
  });

  /// Who acted.
  final String actorUid;

  /// Action name, for example hide or mute.
  final String action;

  /// Content id, member uid, invite id or "space".
  final String target;

  /// UTC time.
  final DateTime at;

  /// Optional note.
  final String? reason;
}

/// Persisted safety state. Every change writes its [AuditRecord] in the same operation; posting is
/// not a moderation action and is not audited. The audit log can only be appended to.
abstract interface class SafetyStore {
  /// Saves a new post or message.
  Future<void> addContent(ClubContent content);

  /// The post or message with [id], or null.
  Future<ClubContent?> content(String id);

  /// Posts and comments (toUid == null), oldest first.
  Future<List<ClubContent>> posts();

  /// Direct messages sent or received by [uid], oldest first.
  Future<List<ClubContent>> messagesFor(String uid);

  /// Adds a report. A second report of the same content by the same member changes nothing and
  /// writes no audit record.
  Future<void> addReport(ContentReport report, AuditRecord audit);

  /// Waiting reports, oldest first.
  Future<List<ContentReport>> reports();

  /// Sets hidden on content and drops its reports.
  Future<void> hide(String contentId, AuditRecord audit);

  /// Sets blurred on content and drops its reports.
  Future<void> blur(String contentId, AuditRecord audit);

  /// Drops the reports for content without changing it.
  Future<void> dismiss(String contentId, AuditRecord audit);

  /// Mutes [uid] until [until]; a null [until] means until lifted. Replaces an earlier mute.
  Future<void> mute(String uid, DateTime? until, AuditRecord audit);

  /// Lifts a mute.
  Future<void> unmute(String uid, AuditRecord audit);

  /// Whether [uid] is muted at [now].
  Future<bool> isMuted(String uid, DateTime now);

  /// Whether the space is paused. Defaults to false.
  Future<bool> paused();

  /// Pauses or resumes the space.
  Future<void> setPaused(bool value, AuditRecord audit);

  /// Whether the organizer has enabled direct messages. Defaults to false.
  Future<bool> dmEnabled();

  /// Enables or disables direct messages.
  Future<void> setDmEnabled(bool value, AuditRecord audit);

  /// Whether [uid] allows direct messages. Defaults to false.
  Future<bool> dmOptIn(String uid);

  /// Records the member's own direct message choice.
  Future<void> setDmOptIn(String uid, bool value, AuditRecord audit);

  /// Appends a record for an action outside this store (invites, roles).
  Future<void> record(AuditRecord audit);

  /// Full audit log, oldest first.
  Future<List<AuditRecord>> auditLog();
}
