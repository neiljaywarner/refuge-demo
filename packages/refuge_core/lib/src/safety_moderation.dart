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

  /// Whether [targetId] is hidden or removed from member view.
  bool isHidden(String targetId) => _hiddenIds.contains(targetId);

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
  SafetyReport report({
    required SafetyTargetKind kind,
    required String targetId,
    required String reporterId,
    DateTime? at,
  }) {
    final createdAt = at ?? DateTime.now().toUtc();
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

  /// Hides [targetId] and clears matching reports from the queue.
  void hide({required String targetId, required String actorId, DateTime? at}) {
    _hiddenIds.add(targetId);
    _reports.removeWhere((report) => report.targetId == targetId);
    _record(.hide, actorId, targetId, at ?? DateTime.now().toUtc());
  }

  /// Removes [targetId] from member view and clears matching reports.
  void remove({required String targetId, required String actorId, DateTime? at}) {
    _hiddenIds.add(targetId);
    _reports.removeWhere((report) => report.targetId == targetId);
    _record(.remove, actorId, targetId, at ?? DateTime.now().toUtc());
  }

  /// Mutes [memberId] so they cannot post or send direct messages.
  void mute({required String memberId, required String actorId, DateTime? at}) {
    _mutedIds.add(memberId);
    _record(.mute, actorId, memberId, at ?? DateTime.now().toUtc());
  }

  /// Lifts a mute for [memberId].
  void unmute({required String memberId, required String actorId, DateTime? at}) {
    _mutedIds.remove(memberId);
    _record(.unmute, actorId, memberId, at ?? DateTime.now().toUtc());
  }

  /// Pauses the space so members cannot post.
  void pauseSpace({required String actorId, DateTime? at}) {
    _paused = true;
    _record(.pause, actorId, 'space', at ?? DateTime.now().toUtc());
  }

  /// Resumes posting in the space.
  void resumeSpace({required String actorId, DateTime? at}) {
    _paused = false;
    _record(.resume, actorId, 'space', at ?? DateTime.now().toUtc());
  }

  void _record(SafetyAuditAction action, String actorId, String targetId, DateTime at) =>
      _audit.add(.new(action: action, actorId: actorId, targetId: targetId, at: at));
}
