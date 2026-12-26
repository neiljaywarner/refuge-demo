import 'safety_store.dart';

/// An in-memory implementation of [SafetyStore].
final class InMemorySafetyStore implements SafetyStore {
  /// Creates an empty store.
  InMemorySafetyStore();

  /// The content storage.
  final Map<String, ClubContent> _contents = {};

  /// The report storage.
  final Map<String, Set<ContentReport>> _reports = {};

  /// The audit log.
  final List<AuditRecord> _auditLog = [];

  /// The mute registry.
  final Map<String, DateTime?> _mutes = {};

  /// The pause state.
  bool _isPaused = false;

  /// The DM enabled state.
  bool _dmEnabled = false;

  /// The DM opt-in registry.
  final Map<String, bool> _dmOptIn = {};

  @override
  Future<void> addContent(ClubContent content) async {
    _contents[content.id] = content;
  }

  @override
  Future<ClubContent?> content(String id) async => _contents[id];

  @override
  Future<List<ClubContent>> posts() async =>
      _contents.values.where((c) => c.toUid == null).toList();

  @override
  Future<List<ClubContent>> messagesFor(String uid) async => _contents.values
      .where((c) => c.toUid != null && (c.toUid == uid || c.authorUid == uid))
      .toList();

  @override
  Future<void> addReport(ContentReport report, AuditRecord audit) async {
    final reports = _reports.putIfAbsent(report.contentId, () => {});
    final exists = reports.any((r) => r.reporterUid == report.reporterUid);

    if (!exists) {
      reports.add(report);
      _auditLog.add(audit);
    }
  }

  @override
  Future<List<ContentReport>> reports() async =>
      _reports.values.expand((e) => e).toList()..sort((a, b) => a.createdAt.compareTo(b.createdAt));

  @override
  Future<void> hide(String contentId, AuditRecord audit) async {
    final content = _contents[contentId];
    if (content != null) {
      _contents[contentId] = ClubContent(
        id: content.id,
        authorUid: content.authorUid,
        text: content.text,
        createdAt: content.createdAt,
        toUid: content.toUid,
        replyTo: content.replyTo,
        blurred: content.blurred,
        hidden: true,
      );
      _reports.remove(contentId);
      _auditLog.add(audit);
    }
  }

  @override
  Future<void> blur(String contentId, AuditRecord audit) async {
    final content = _contents[contentId];
    if (content != null) {
      _contents[contentId] = ClubContent(
        id: content.id,
        authorUid: content.authorUid,
        text: content.text,
        createdAt: content.createdAt,
        toUid: content.toUid,
        replyTo: content.replyTo,
        blurred: true,
        hidden: content.hidden,
      );
      _reports.remove(contentId);
      _auditLog.add(audit);
    }
  }

  @override
  Future<void> dismiss(String contentId, AuditRecord audit) async {
    _reports.remove(contentId);
    _auditLog.add(audit);
  }

  @override
  Future<void> mute(String uid, DateTime? until, AuditRecord audit) async {
    _mutes[uid] = until;
    _auditLog.add(audit);
  }

  @override
  Future<void> unmute(String uid, AuditRecord audit) async {
    _mutes.remove(uid);
    _auditLog.add(audit);
  }

  @override
  Future<bool> isMuted(String uid, DateTime now) async {
    if (!_mutes.containsKey(uid)) return false;
    final until = _mutes[uid];
    return until == null || until.isAfter(now);
  }

  @override
  Future<bool> paused() async => _isPaused;

  @override
  Future<void> setPaused(bool value, AuditRecord audit) async {
    _isPaused = value;
    _auditLog.add(audit);
  }

  @override
  Future<bool> dmEnabled() async => _dmEnabled;

  @override
  Future<void> setDmEnabled(bool value, AuditRecord audit) async {
    _dmEnabled = value;
    _auditLog.add(audit);
  }

  @override
  Future<bool> dmOptIn(String uid) async => _dmOptIn[uid] ?? false;

  @override
  Future<void> setDmOptIn(String uid, bool value, AuditRecord audit) async {
    _dmOptIn[uid] = value;
    _auditLog.add(audit);
  }

  @override
  Future<void> record(AuditRecord audit) async {
    _auditLog.add(audit);
  }

  @override
  Future<List<AuditRecord>> auditLog() async => List.unmodifiable(_auditLog);
}
