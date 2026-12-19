import 'package:flutter/foundation.dart';

/// Who is asking for a call token.
enum VideoCallJoinKind {
  /// Signed-in member.
  member,

  /// Guest arriving through an invite.
  guestInvite,
}

/// Input for a token mint, shaped for a Serverpod member or guest-invite join.
@immutable
class VideoCallTokenRequest {
  /// Creates a mint request.
  const VideoCallTokenRequest({
    required this.callId,
    required this.userId,
    this.guestInviteId,
    this.kind = VideoCallJoinKind.member,
  });

  /// Call the token is allowed to join.
  final String callId;

  /// Member id, or a guest id when [kind] is [VideoCallJoinKind.guestInvite].
  final String userId;

  /// Invite id when [kind] is [VideoCallJoinKind.guestInvite].
  final String? guestInviteId;

  /// Member or guest-invite join.
  final VideoCallJoinKind kind;
}

/// Short-lived call credential returned by a [VideoCallTokenProvider].
@immutable
class VideoCallToken {
  /// Creates a token that expires at [expiresAt].
  const VideoCallToken({required this.value, required this.expiresAt});

  /// Opaque credential. Callers mint this outside the package.
  final String value;

  /// Instant after which the credential should be refreshed.
  final DateTime expiresAt;

  /// Whether [now] is at or past [expiresAt].
  bool isExpired(DateTime now) => !expiresAt.isAfter(now);
}

/// Mints a [VideoCallToken] for [request]. Compatible with a server mint endpoint.
typedef VideoCallTokenProvider = Future<VideoCallToken> Function(VideoCallTokenRequest request);

/// Failure from a call client or a token refresh.
class VideoCallException implements Exception {
  /// Creates an exception with a tenant-neutral [message].
  const VideoCallException(this.message);

  /// What failed, without credentials.
  final String message;

  @override
  String toString() => 'VideoCallException: $message';
}
