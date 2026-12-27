import 'dart:async';

import 'safety_store.dart';

/// Server-side membership roles.
enum ClubRole {
  /// Runs the club: invites, roles and removals.
  organizer,

  /// Reviews reports.
  moderator,

  /// Reads and takes part.
  member,
}

/// Things a role may do.
enum ClubPermission {
  /// Read the feed, events and member list.
  viewContent,

  /// Create, list and revoke invites.
  manageInvites,

  /// Change roles and remove members.
  manageRoles,

  /// Act on reported content.
  moderate,

  /// Change club-wide safety settings such as direct messages.
  manageSettings,

  /// Read the moderation audit log.
  readAuditLog,
}

/// Determines if a [role] has the specified [permission].
bool roleAllows(ClubRole role, ClubPermission permission) => switch (role) {
  ClubRole.organizer => true,
  ClubRole.moderator =>
    permission == ClubPermission.viewContent || permission == ClubPermission.moderate,
  ClubRole.member => permission == ClubPermission.viewContent,
};

/// Represents a member of a club.
final class ClubMember {
  /// Creates a [ClubMember].
  const ClubMember({required this.uid, required this.displayName, required this.role});

  /// The unique identifier for the member.
  final String uid;

  /// The display name of the member.
  final String displayName;

  /// The role assigned to the member.
  final ClubRole role;
}

/// Represents an invitation to join a club.
final class ClubInvite {
  /// Creates a [ClubInvite].
  const ClubInvite({
    required this.id,
    required this.codeHash,
    required this.createdBy,
    required this.maxUses,
    required this.usesCount,
    required this.expiresAt,
    this.revokedAt,
  });

  /// The unique identifier for the invite.
  final String id;

  /// The hashed code required to redeem the invite.
  final String codeHash;

  /// The UID of the user who created the invite.
  final String createdBy;

  /// The maximum number of times this invite can be used.
  final int maxUses;

  /// The number of times this invite has been used.
  final int usesCount;

  /// The timestamp when the invite expires.
  final DateTime expiresAt;

  /// The timestamp when the invite was revoked, if any.
  final DateTime? revokedAt;

  /// Returns true if the invite is still valid for use.
  bool isUsableAt(DateTime now) =>
      revokedAt == null && now.isBefore(expiresAt) && usesCount < maxUses;
}

/// Outcome of a role change or removal.
enum MemberChange {
  /// The change was applied.
  ok,

  /// No member has that id.
  notFound,

  /// The club would be left without an organizer.
  lastOrganizer,
}

/// Interface for managing club membership and invitations.
abstract interface class ClubStore {
  /// Retrieves the [member] for the given [uid].
  Future<ClubMember?> member(String uid);

  /// Returns a list of all [members].
  Future<List<ClubMember>> members();

  /// Creates the member only if absent; returns the stored member.
  Future<ClubMember> addMember(ClubMember member);

  /// Claims the first organizer seat only when the club has no members.
  ///
  /// Returns the stored member when [member.uid] is already present. Returns
  /// null when the club already has at least one other member. Concurrent
  /// callers cannot both become organizer.
  Future<ClubMember?> claimFirstOrganizer(ClubMember member);

  /// Creates a new [invite].
  Future<void> createInvite(ClubInvite invite, {AuditRecord? audit});

  /// Returns a list of all [invites].
  Future<List<ClubInvite>> invites();

  /// False when no invite has that id.
  Future<bool> revokeInvite(String id, DateTime now, {AuditRecord? audit});

  /// Atomically consumes one use of the usable invite with [codeHash] and adds
  /// [member]. Returns null (and changes nothing) when no usable invite matches.
  /// A uid that is already a member gets its stored member back without
  /// consuming a use.
  Future<ClubMember?> redeemInvite(
    String codeHash,
    ClubMember member,
    DateTime now, {
    AuditRecord? audit,
  });

  /// Refuses to demote the only organizer.
  Future<MemberChange> setRole(String uid, ClubRole role, {AuditRecord? audit});

  /// Refuses to remove the only organizer.
  Future<MemberChange> removeMember(String uid, {AuditRecord? audit});
}

/// An in-memory implementation of [ClubStore].
final class InMemoryClubStore implements ClubStore {
  /// Creates the store; [onAudit] receives the record for each applied change.
  InMemoryClubStore({this.onAudit});

  /// Where audit records go.
  final Future<void> Function(AuditRecord audit)? onAudit;

  Future<void> _record(AuditRecord? audit) async {
    if (audit != null) await onAudit?.call(audit);
  }

  final Map<String, ClubMember> _members = {};
  final Map<String, ClubInvite> _invites = {};
  Future<void> _claimLock = Future<void>.value();

  Future<T> _serializedClaim<T>(Future<T> Function() action) {
    final previous = _claimLock;
    final gate = Completer<void>();
    _claimLock = gate.future;
    return previous.then((_) => action()).whenComplete(gate.complete);
  }

  @override
  Future<ClubMember?> member(String uid) async => _members[uid];

  @override
  Future<List<ClubMember>> members() async => _members.values.toList();

  @override
  Future<ClubMember> addMember(ClubMember member) async =>
      _members.putIfAbsent(member.uid, () => member);

  @override
  Future<ClubMember?> claimFirstOrganizer(ClubMember member) => _serializedClaim(() async {
    final existing = _members[member.uid];
    if (existing != null) return existing;
    if (_members.isNotEmpty) return null;
    _members[member.uid] = member;
    return member;
  });

  @override
  Future<void> createInvite(ClubInvite invite, {AuditRecord? audit}) async {
    _invites[invite.id] = invite;
    await _record(audit);
  }

  @override
  Future<List<ClubInvite>> invites() async => _invites.values.toList();

  @override
  Future<bool> revokeInvite(String id, DateTime now, {AuditRecord? audit}) async {
    final invite = _invites[id];
    if (invite == null) return false;
    final updated = ClubInvite(
      id: invite.id,
      codeHash: invite.codeHash,
      createdBy: invite.createdBy,
      maxUses: invite.maxUses,
      usesCount: invite.usesCount,
      expiresAt: invite.expiresAt,
      revokedAt: now,
    );
    _invites[id] = updated;
    await _record(audit);
    return true;
  }

  @override
  Future<ClubMember?> redeemInvite(
    String codeHash,
    ClubMember member,
    DateTime now, {
    AuditRecord? audit,
  }) async {
    if (_members.containsKey(member.uid)) return _members[member.uid];

    final invite = _invites.values.firstWhere(
      (i) => i.codeHash == codeHash && i.isUsableAt(now),
      orElse: () => ClubInvite(
        id: '',
        codeHash: '',
        createdBy: '',
        maxUses: 0,
        usesCount: 0,
        expiresAt: DateTime(0),
      ),
    );

    if (invite.id.isEmpty) return null;

    final updatedInvite = ClubInvite(
      id: invite.id,
      codeHash: invite.codeHash,
      createdBy: invite.createdBy,
      maxUses: invite.maxUses,
      usesCount: invite.usesCount + 1,
      expiresAt: invite.expiresAt,
      revokedAt: invite.revokedAt,
    );

    _invites[invite.id] = updatedInvite;
    final added = await addMember(member);
    await _record(audit);
    return added;
  }

  @override
  Future<MemberChange> setRole(String uid, ClubRole role, {AuditRecord? audit}) async {
    final current = _members[uid];
    if (current == null) return MemberChange.notFound;

    final organizers = _members.values.where((m) => m.role == ClubRole.organizer);
    if (current.role == ClubRole.organizer &&
        role != ClubRole.organizer &&
        organizers.length <= 1) {
      return MemberChange.lastOrganizer;
    }

    _members[uid] = ClubMember(uid: current.uid, displayName: current.displayName, role: role);
    await _record(audit);
    return MemberChange.ok;
  }

  @override
  Future<MemberChange> removeMember(String uid, {AuditRecord? audit}) async {
    final current = _members[uid];
    if (current == null) return MemberChange.notFound;

    if (current.role == ClubRole.organizer) {
      final organizers = _members.values.where((m) => m.role == ClubRole.organizer);
      if (organizers.length <= 1) return MemberChange.lastOrganizer;
    }

    _members.remove(uid);
    await _record(audit);
    return MemberChange.ok;
  }
}
