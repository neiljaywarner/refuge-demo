/// Supported Refuge demo flavors.
enum DemoFlavor {
  /// Neutral demo (`demo.refugesite.com`).
  demo('demo', 'Northstar Maker Collective'),

  /// Unofficial BEMA palette skin (`bemademo.refugesite.com`).
  bemademo('bemademo', 'Text & Context Study Group');

  const DemoFlavor(this.slug, this.communityName);

  /// Short URL/API identifier (`demo` or `bemademo`).
  final String slug;

  /// Human-readable default community title.
  final String communityName;

  /// Resolves a [DemoFlavor] from a string slug, defaulting to [DemoFlavor.demo].
  static DemoFlavor fromSlug(String? slug) {
    return DemoFlavor.values.firstWhere(
      (value) => value.slug == slug,
      orElse: () => DemoFlavor.demo,
    );
  }
}

/// Fictional persona participating in a demo site.
class DemoPersona {
  /// Creates a [DemoPersona].
  const DemoPersona({
    required this.id,
    required this.handle,
    required this.displayName,
    required this.roleLabel,
    required this.avatarHex,
    required this.bio,
  });

  /// Deserializes a [DemoPersona] from JSON.
  factory DemoPersona.fromJson(Map<String, dynamic> json) {
    return DemoPersona(
      id: (json['id'] ?? '').toString(),
      handle: (json['handle'] ?? '').toString(),
      displayName: (json['displayName'] ?? '').toString(),
      roleLabel: (json['roleLabel'] ?? '').toString(),
      avatarHex: (json['avatarColor'] ?? '#334155').toString(),
      bio: (json['bio'] ?? '').toString(),
    );
  }

  /// Stable persona ID.
  final String id;

  /// Fictional handle (no real emails or accounts).
  final String handle;

  /// Fictional display name.
  final String displayName;

  /// Community role badge.
  final String roleLabel;

  /// Hex color string used for abstract avatar initials.
  final String avatarHex;

  /// Short fictional bio.
  final String bio;

  /// Extracts up to two uppercase initials for an abstract avatar circle.
  String get initials {
    final parts = displayName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }
}

/// Community discussion post displayed in a demo feed.
class DemoPost {
  /// Creates a [DemoPost].
  const DemoPost({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.authorHandle,
    required this.spaceName,
    required this.title,
    required this.body,
    required this.createdAt,
  });

  /// Deserializes a [DemoPost] from JSON.
  factory DemoPost.fromJson(Map<String, dynamic> json) {
    return DemoPost(
      id: (json['id'] ?? '').toString(),
      authorId: (json['authorId'] ?? '').toString(),
      authorName: (json['authorName'] ?? '').toString(),
      authorHandle: (json['authorHandle'] ?? '').toString(),
      spaceName: (json['spaceName'] ?? 'General').toString(),
      title: (json['title'] ?? '').toString(),
      body: (json['body'] ?? '').toString(),
      createdAt:
          DateTime.tryParse((json['createdAt'] ?? '').toString()) ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    );
  }

  /// Post identifier.
  final String id;

  /// Author persona ID.
  final String authorId;

  /// Author display name.
  final String authorName;

  /// Author handle.
  final String authorHandle;

  /// Topic space label.
  final String spaceName;

  /// Post headline.
  final String title;

  /// Post body text.
  final String body;

  /// Creation timestamp in UTC.
  final DateTime createdAt;
}

/// Visitor-authored direct message to a fictional seeded persona.
class DemoDirectMessage {
  /// Creates a [DemoDirectMessage].
  const DemoDirectMessage({
    required this.id,
    required this.recipientId,
    required this.recipientName,
    required this.body,
    required this.createdAt,
  });

  /// Deserializes a [DemoDirectMessage] from browser `localStorage` JSON.
  factory DemoDirectMessage.fromJson(Map<String, dynamic> json) {
    return DemoDirectMessage(
      id: (json['id'] ?? '').toString(),
      recipientId: (json['recipientId'] ?? '').toString(),
      recipientName: (json['recipientName'] ?? '').toString(),
      body: (json['body'] ?? '').toString(),
      createdAt:
          DateTime.tryParse((json['createdAt'] ?? '').toString()) ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    );
  }

  /// Stable message identifier.
  final String id;

  /// Target persona ID.
  final String recipientId;

  /// Cached display name for the recipient at send time.
  final String recipientName;

  /// Message body text.
  final String body;

  /// Creation timestamp in UTC.
  final DateTime createdAt;

  /// Serializes this message for `DemoLocalStore` persistence.
  Map<String, Object?> toJson() => {
    'id': id,
    'recipientId': recipientId,
    'recipientName': recipientName,
    'body': body,
    'createdAt': createdAt.toUtc().toIso8601String(),
  };
}

/// Sample upcoming group call card displayed in the demo.
class DemoCall {
  /// Creates a [DemoCall].
  const DemoCall({
    required this.id,
    required this.title,
    required this.hostName,
    required this.startsAt,
    required this.roomCode,
  });

  /// Deserializes a [DemoCall] from JSON.
  factory DemoCall.fromJson(Map<String, dynamic> json) {
    return DemoCall(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      hostName: (json['hostName'] ?? '').toString(),
      startsAt:
          DateTime.tryParse((json['startsAt'] ?? '').toString()) ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      roomCode: (json['roomCode'] ?? '').toString(),
    );
  }

  /// Call identifier.
  final String id;

  /// Call title.
  final String title;

  /// Fictional host name.
  final String hostName;

  /// Scheduled start time in UTC.
  final DateTime startsAt;

  /// Non-secret demo room slug.
  final String roomCode;
}

/// Complete community state returned by `/api/v1/snapshot` or local preview.
class DemoSnapshot {
  /// Creates a [DemoSnapshot].
  const DemoSnapshot({
    required this.flavor,
    required this.displayName,
    required this.personas,
    required this.posts,
    required this.calls,
    this.isOfflineFallback = false,
  });

  /// Deserializes a [DemoSnapshot] from server JSON.
  factory DemoSnapshot.fromJson(Map<String, dynamic> json) {
    final rawPersonas = (json['personas'] as List<dynamic>? ?? const []);
    final rawPosts = (json['posts'] as List<dynamic>? ?? const []);
    final rawCalls = (json['calls'] as List<dynamic>? ?? const []);
    return DemoSnapshot(
      flavor: DemoFlavor.fromSlug(json['flavor']?.toString()),
      displayName: (json['displayName'] ?? 'Refuge Demo').toString(),
      personas: [
        for (final item in rawPersonas.whereType<Map<String, dynamic>>())
          DemoPersona.fromJson(item),
      ],
      posts: [
        for (final item in rawPosts.whereType<Map<String, dynamic>>())
          DemoPost.fromJson(item),
      ],
      calls: [
        for (final item in rawCalls.whereType<Map<String, dynamic>>())
          DemoCall.fromJson(item),
      ],
    );
  }

  /// Active demo flavor.
  final DemoFlavor flavor;

  /// Server display label.
  final String displayName;

  /// Available fictional personas.
  final List<DemoPersona> personas;

  /// Ordered feed posts.
  final List<DemoPost> posts;

  /// Scheduled demo calls.
  final List<DemoCall> calls;

  /// True when loaded from local preview fixtures rather than a live server.
  final bool isOfflineFallback;

  /// Returns a copy with an added [post] prepended to the feed.
  DemoSnapshot prependPost(DemoPost post) {
    return DemoSnapshot(
      flavor: flavor,
      displayName: displayName,
      personas: personas,
      posts: [post, ...posts],
      calls: calls,
      isOfflineFallback: isOfflineFallback,
    );
  }
}
