import 'package:flutter/foundation.dart';

/// Who is asking for a call token.
enum RefugeStreamJoinKind {
  /// Signed-in member.
  member,

  /// Guest arriving through an invite.
  guestInvite,
}

/// Input for a token mint, shaped for a Serverpod member or guest-invite join.
@immutable
class RefugeStreamTokenRequest {
  /// Creates a mint request.
  const RefugeStreamTokenRequest({
    required this.callId,
    required this.userId,
    this.guestInviteId,
    this.kind = RefugeStreamJoinKind.member,
  });

  /// Call the token is allowed to join.
  final String callId;

  /// Member id, or a guest id when [kind] is [RefugeStreamJoinKind.guestInvite].
  final String userId;

  /// Invite id when [kind] is [RefugeStreamJoinKind.guestInvite].
  final String? guestInviteId;

  /// Member or guest-invite join.
  final RefugeStreamJoinKind kind;
}

/// Short-lived call credential returned by a [StreamTokenProvider].
@immutable
class RefugeStreamToken {
  /// Creates a token that expires at [expiresAt].
  const RefugeStreamToken({required this.value, required this.expiresAt});

  /// Opaque credential. Callers mint this outside the package.
  final String value;

  /// Instant after which the credential should be refreshed.
  final DateTime expiresAt;

  /// Whether [now] is at or past [expiresAt].
  bool isExpired(DateTime now) => !expiresAt.isAfter(now);
}

/// Mints a [RefugeStreamToken] for [request]. Compatible with a server mint endpoint.
typedef StreamTokenProvider = Future<RefugeStreamToken> Function(RefugeStreamTokenRequest request);

/// Failure from a call client or a token refresh.
class RefugeStreamException implements Exception {
  /// Creates an exception with a tenant-neutral [message].
  const RefugeStreamException(this.message);

  /// What failed, without credentials.
  final String message;

  @override
  String toString() => 'RefugeStreamException: $message';
}
