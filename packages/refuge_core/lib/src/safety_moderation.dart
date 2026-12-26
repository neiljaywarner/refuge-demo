/// Tenant-neutral safety defaults. Preteen-safe clubs require mutual DM opt-in.
final class SafetyPolicy {
  /// Creates a [SafetyPolicy].
  const SafetyPolicy({this.requireMutualDmOptIn = false});

  /// Open club defaults: direct messages do not need a prior opt-in.
  static const open = SafetyPolicy();

  /// Preteen-safe defaults: both members must allow direct messages.
  static const preteenSafe = SafetyPolicy(requireMutualDmOptIn: true);

  /// When true, a direct message is allowed only after both members opt in.
  final bool requireMutualDmOptIn;
}

/// Kind of content a member can report.
enum SafetyTargetKind {
  /// A space post.
  post,

  /// A direct message.
  message,
}

/// Organizer-visible moderation action names.
enum SafetyAuditAction {
  /// A member submitted a report.
  report,

  /// A moderator hid reported content.
  hide,

  /// A moderator removed reported content.
  remove,

  /// A moderator muted a member.
  mute,

  /// A moderator lifted a mute.
  unmute,

  /// An organizer or moderator paused a space.
  pause,

  /// An organizer or moderator resumed a space.
  resume,
}

/// One report waiting in the moderator queue.
final class SafetyReport {
  /// Creates a [SafetyReport].
  const SafetyReport({
    required this.id,
    required this.kind,
    required this.targetId,
    required this.reporterId,
    required this.createdAt,
  });

  /// Stable report identifier.
  final String id;

  /// Whether the report is about a post or a message.
  final SafetyTargetKind kind;

  /// Identifier of the reported post or message.
  final String targetId;

  /// Member who submitted the report.
  final String reporterId;

  /// UTC time the report was recorded.
  final DateTime createdAt;
}

/// One organizer-visible moderation record.
final class SafetyAuditEntry {
  /// Creates a [SafetyAuditEntry].
  const SafetyAuditEntry({
    required this.action,
    required this.actorId,
    required this.targetId,
    required this.at,
  });

  /// Action that was recorded.
  final SafetyAuditAction action;

  /// Member, moderator, or organizer who took the action.
  final String actorId;

  /// Post, message, member, or space the action applied to.
  final String targetId;

  /// UTC time the action was recorded.
  final DateTime at;
}

/// In-memory report queue, hide/mute/pause tools, DM opt-in, and audit log.
///
/// Callers decide who may moderate. This toolkit does not sign members in or
/// assign roles.
final class SafetyModeration {
  /// Creates a toolkit for [policy]. Defaults to [SafetyPolicy.open].
  SafetyModeration({this.policy = .open});

  /// Active safety defaults for this space.
  final SafetyPolicy policy;

  final List<SafetyReport> _reports = <SafetyReport>[];
  final Set<String> _hiddenIds = <String>{};
  final Set<String> _mutedIds = <String>{};
  final Set<String> _dmOptInIds = <String>{};
  final List<SafetyAuditEntry> _audit = <SafetyAuditEntry>[];
  var _paused = false;
  var _seq = 0;

  /// Reports waiting for a moderator.
  List<SafetyReport> get moderatorQueue => .unmodifiable(_reports);

  /// Organizer-visible history of report, hide, mute, and pause actions.
  List<SafetyAuditEntry> get auditLog => .unmodifiable(_audit);

  /// Whether the active space is paused.
  bool get spacePaused => _paused;

  /// Whether [targetId] of [kind] is hidden or removed from member view.
  bool isHidden(String targetId, {required SafetyTargetKind kind}) =>
      _hiddenIds.contains(_targetKey(kind, targetId));

  /// Whether [memberId] is muted.
  bool isMuted(String memberId) => _mutedIds.contains(memberId);

  /// Whether [memberId] currently allows direct messages.
  bool allowsDirectMessages(String memberId) => _dmOptInIds.contains(memberId);

  /// Members cannot post while muted or while the space is paused.
  bool canPost(String memberId) => !_paused && !_mutedIds.contains(memberId);

  /// Whether [fromId] may send a direct message to [toId].
  bool canSendDirectMessage({required String fromId, required String toId}) {
    if (fromId == toId || _paused || _mutedIds.contains(fromId)) return false;
    if (!policy.requireMutualDmOptIn) return true;
    return _dmOptInIds.contains(fromId) && _dmOptInIds.contains(toId);
  }

  /// Records whether [memberId] allows direct messages.
  void setDirectMessageOptIn({required String memberId, required bool allowed}) =>
      allowed ? _dmOptInIds.add(memberId) : _dmOptInIds.remove(memberId);

  /// Adds a post or message report to the moderator queue.
  ///
  /// A second report of the same [kind] and [targetId] returns the waiting
  /// report and does not add another audit row.
  SafetyReport report({
    required SafetyTargetKind kind,
    required String targetId,
    required String reporterId,
    DateTime? at,
  }) {
    for (final existing in _reports) {
      if (existing.kind == kind && existing.targetId == targetId) return existing;
    }
    final createdAt = _utc(at);
    final entry = SafetyReport(
      id: 'report-${++_seq}',
      kind: kind,
      targetId: targetId,
      reporterId: reporterId,
      createdAt: createdAt,
    );
    _reports.add(entry);
    _record(.report, reporterId, targetId, createdAt);
    return entry;
  }

  /// Drops matching reports from the queue without hiding the target.
  void dismiss({required SafetyTargetKind kind, required String targetId}) =>
      _reports.removeWhere((report) => report.kind == kind && report.targetId == targetId);

  /// Hides [targetId] of [kind] and clears matching reports from the queue.
  void hide({
    required SafetyTargetKind kind,
    required String targetId,
    required String actorId,
    DateTime? at,
  }) {
    _hiddenIds.add(_targetKey(kind, targetId));
    dismiss(kind: kind, targetId: targetId);
    _record(.hide, actorId, targetId, _utc(at));
  }

  /// Removes [targetId] of [kind] from member view and clears matching reports.
  void remove({
    required SafetyTargetKind kind,
    required String targetId,
    required String actorId,
    DateTime? at,
  }) {
    _hiddenIds.add(_targetKey(kind, targetId));
    dismiss(kind: kind, targetId: targetId);
    _record(.remove, actorId, targetId, _utc(at));
  }

  /// Mutes [memberId] so they cannot post or send direct messages.
  void mute({required String memberId, required String actorId, DateTime? at}) {
    _mutedIds.add(memberId);
    _record(.mute, actorId, memberId, _utc(at));
  }

  /// Lifts a mute for [memberId].
  void unmute({required String memberId, required String actorId, DateTime? at}) {
    _mutedIds.remove(memberId);
    _record(.unmute, actorId, memberId, _utc(at));
  }

  /// Pauses the space so members cannot post.
  void pauseSpace({required String actorId, DateTime? at}) {
    _paused = true;
    _record(.pause, actorId, 'space', _utc(at));
  }

  /// Resumes posting in the space.
  void resumeSpace({required String actorId, DateTime? at}) {
    _paused = false;
    _record(.resume, actorId, 'space', _utc(at));
  }

  DateTime _utc(DateTime? at) => at?.toUtc() ?? DateTime.now().toUtc();

  String _targetKey(SafetyTargetKind kind, String targetId) => '${kind.name}:$targetId';

  void _record(SafetyAuditAction action, String actorId, String targetId, DateTime at) =>
      _audit.add(.new(action: action, actorId: actorId, targetId: targetId, at: at));
}
