import 'tenant_template.dart';

/// Legacy two-community flavor enum retained for one release while apps migrate to [TenantTemplate].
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
  static DemoFlavor fromSlug(String? slug) =>
      DemoFlavor.values.firstWhere((value) => value.slug == slug, orElse: () => .demo);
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
  factory DemoPersona.fromJson(Map<String, dynamic> json) => DemoPersona(
    id: (json['id'] ?? '').toString(),
    handle: (json['handle'] ?? '').toString(),
    displayName: (json['displayName'] ?? '').toString(),
    roleLabel: (json['roleLabel'] ?? '').toString(),
    avatarHex: (json['avatarColor'] ?? '#334155').toString(),
    bio: (json['bio'] ?? '').toString(),
  );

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
    final parts = displayName.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }
}

/// Optional additive metadata carried on a [DemoPost] or session row.
///
/// Media playback identifiers and reference lists live here rather than on
/// spaces so neutral core spaces remain tenant-agnostic (`#80`).
class PostMetadata {
  /// Creates [PostMetadata] with normalized optional fields and unknown [extra] keys.
  PostMetadata({
    String? muxPlaybackId,
    List<String> scriptureRefs = const [],
    Map<String, Object?> extra = const {},
  }) : muxPlaybackId = _normalizeOptionalString(muxPlaybackId),
       scriptureRefs = List.unmodifiable([
         for (final ref in scriptureRefs)
           if (ref.trim().isNotEmpty) ref.trim(),
       ]),
       extra = Map.unmodifiable(_stripReservedMetadataKeys(extra));

  /// Deserializes [PostMetadata] from JSON, preserving unknown keys for forward compatibility.
  factory PostMetadata.fromJson(Map<String, dynamic> json) {
    final rawRefs = json['scripture_refs'] ?? json['scriptureRefs'];
    final refs = <String>[
      if (rawRefs is List<dynamic>)
        for (final item in rawRefs)
          if (item != null && item.toString().trim().isNotEmpty) item.toString().trim(),
    ];
    final playback = json['mux_playback_id'] ?? json['muxPlaybackId'];
    final extra = <String, Object?>{
      for (final entry in json.entries)
        if (!_reservedMetadataKeys.contains(entry.key) ||
            (entry.key == 'scriptureRefs' && entry.value is! List<dynamic>))
          entry.key: entry.value,
    };
    return PostMetadata(
      muxPlaybackId: playback is String ? playback : playback?.toString(),
      scriptureRefs: refs,
      extra: extra,
    );
  }

  /// Parses [raw] into [PostMetadata], returning `null` when null or empty.
  static PostMetadata? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final parsed = PostMetadata.fromJson(Map<String, dynamic>.from(raw));
    return parsed.isEmpty ? null : parsed;
  }

  static const _reservedMetadataKeys = {
    'mux_playback_id',
    'muxPlaybackId',
    'scripture_refs',
    'scriptureRefs',
  };

  /// Opaque playback identifier consumed only by a tenant's media player package.
  final String? muxPlaybackId;

  /// Optional list of passage or text references attached to a session or post.
  final List<String> scriptureRefs;

  /// Forward-compatible unknown extension keys preserved across round-trips.
  final Map<String, Object?> extra;

  /// Whether no playback id, references, or extension keys are present.
  bool get isEmpty => muxPlaybackId == null && scriptureRefs.isEmpty && extra.isEmpty;

  /// Serializes metadata using snake_case wire keys plus any [extra] keys.
  Map<String, Object?> toJson() => {
    ...extra,
    if (muxPlaybackId != null) 'mux_playback_id': muxPlaybackId,
    if (scriptureRefs.isNotEmpty) 'scripture_refs': scriptureRefs,
  };
}

String? _normalizeOptionalString(String? value) {
  if (value == null) return null;
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

Map<String, Object?> _stripReservedMetadataKeys(Map<String, Object?> raw) => {
  for (final entry in raw.entries)
    if (!PostMetadata._reservedMetadataKeys.contains(entry.key)) entry.key: entry.value,
};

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
    this.spaceId,
    this.kind,
    this.metadata,
  });

  /// Deserializes a [DemoPost] from JSON, preserving legacy `spaceName`-only snapshots.
  factory DemoPost.fromJson(Map<String, dynamic> json) => DemoPost(
    id: (json['id'] ?? '').toString(),
    authorId: (json['authorId'] ?? '').toString(),
    authorName: (json['authorName'] ?? '').toString(),
    authorHandle: (json['authorHandle'] ?? '').toString(),
    spaceName: (json['spaceName'] ?? 'General').toString(),
    spaceId: _normalizeOptionalString(json['spaceId']?.toString()),
    title: (json['title'] ?? '').toString(),
    body: (json['body'] ?? '').toString(),
    createdAt:
        DateTime.tryParse((json['createdAt'] ?? '').toString()) ??
        DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    kind: _normalizeOptionalString(json['kind']?.toString()),
    metadata: PostMetadata.tryParse(json['metadata']),
  );

  /// Post identifier.
  final String id;

  /// Author persona ID.
  final String authorId;

  /// Author display name.
  final String authorName;

  /// Author handle.
  final String authorHandle;

  /// Legacy or fallback topic space label.
  final String spaceName;

  /// Optional canonical [Space.id] or [Space.slug] reference (`#63`).
  final String? spaceId;

  /// Post headline.
  final String title;

  /// Post body text.
  final String body;

  /// Creation timestamp in UTC.
  final DateTime createdAt;

  /// Optional post kind (for example `session` or `reflection`).
  final String? kind;

  /// Optional tenant-specific metadata (for example `mux_playback_id`, `scripture_refs`).
  final PostMetadata? metadata;

  /// Resolves the display label for this post against [spaces], falling back to [spaceName].
  String resolveSpaceName(Iterable<Space> spaces) {
    final target = spaceId;
    if (target != null) {
      for (final space in spaces) {
        if (space.id == target) return space.name;
      }
      for (final space in spaces) {
        if (space.slug == target) return space.name;
      }
    }
    return spaceName;
  }

  /// Serializes this [DemoPost], omitting unset optional [spaceId], [kind], and [metadata].
  Map<String, Object?> toJson() => {
    'id': id,
    'authorId': authorId,
    'authorName': authorName,
    'authorHandle': authorHandle,
    'spaceName': spaceName,
    if (spaceId != null) 'spaceId': spaceId,
    'title': title,
    'body': body,
    'createdAt': createdAt.toUtc().toIso8601String(),
    if (kind != null) 'kind': kind,
    if (metadata != null && !metadata!.isEmpty) 'metadata': metadata!.toJson(),
  };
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
  factory DemoDirectMessage.fromJson(Map<String, dynamic> json) => DemoDirectMessage(
    id: (json['id'] ?? '').toString(),
    recipientId: (json['recipientId'] ?? '').toString(),
    recipientName: (json['recipientName'] ?? '').toString(),
    body: (json['body'] ?? '').toString(),
    createdAt:
        DateTime.tryParse((json['createdAt'] ?? '').toString()) ??
        DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
  );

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
  factory DemoCall.fromJson(Map<String, dynamic> json) => DemoCall(
    id: (json['id'] ?? '').toString(),
    title: (json['title'] ?? '').toString(),
    hostName: (json['hostName'] ?? '').toString(),
    startsAt:
        DateTime.tryParse((json['startsAt'] ?? '').toString()) ??
        DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    roomCode: (json['roomCode'] ?? '').toString(),
  );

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

/// Toggleable capability modules available per isolated tenant deployment.
enum TenantFeature {
  /// Community spaces and posts feed (`demo_posts`).
  community('community'),

  /// Peer direct messages (`demo_direct_messages`).
  directMessages('direct_messages'),

  /// Group video/audio call schedule cards (`demo_calls`).
  calls('calls'),

  /// Recreation club booking slots and signups (`club_slots`, `club_signups`).
  clubs('clubs'),

  /// Self-paced course modules (`course_modules`).
  courses('courses');

  const TenantFeature(this.wireName);

  /// Canonical snake_case identifier used on HTTP/config boundaries.
  final String wireName;

  /// Parses a wire or camelCase feature name, returning `null` if unknown.
  static TenantFeature? fromWire(String? raw) =>
      switch (raw?.trim().toLowerCase().replaceAll('_', '')) {
        'community' => .community,
        'directmessages' => .directMessages,
        'calls' => .calls,
        'clubs' => .clubs,
        'courses' => .courses,
        _ => null,
      };
}

/// Per-tenant capability flags enforced across UI, server routes, and sync.
class TenantFeatureConfig {
  /// Creates a [TenantFeatureConfig].
  const TenantFeatureConfig({
    this.community = true,
    this.directMessages = true,
    this.calls = true,
    this.clubs = true,
    this.courses = true,
  });

  /// Returns the default capability flags for an isolated demo [flavor].
  factory TenantFeatureConfig.forFlavor(String flavor) => flavor == 'bemademo'
      ? const TenantFeatureConfig(
          community: true,
          directMessages: false,
          calls: false,
          clubs: false,
          courses: true,
        )
      : const TenantFeatureConfig();

  /// Parses comma-separated `TENANT_FEATURES` config, falling back when unset.
  factory TenantFeatureConfig.fromCsv(
    String? raw, {
    TenantFeatureConfig fallback = const TenantFeatureConfig(),
  }) {
    if (raw == null || raw.trim().isEmpty) return fallback;
    final enabled = <TenantFeature>{
      for (final token in raw.split(',')) ?TenantFeature.fromWire(token),
    };
    return TenantFeatureConfig(
      community: enabled.contains(TenantFeature.community),
      directMessages: enabled.contains(TenantFeature.directMessages),
      calls: enabled.contains(TenantFeature.calls),
      clubs: enabled.contains(TenantFeature.clubs),
      courses: enabled.contains(TenantFeature.courses),
    );
  }

  /// Parses flags from JSON (`features`), falling back on missing keys.
  factory TenantFeatureConfig.fromJson(
    Object? raw, {
    TenantFeatureConfig fallback = const TenantFeatureConfig(),
  }) {
    if (raw is! Map) return fallback;
    bool flag(String camel, String snake, bool defaultValue) {
      final value = raw[camel] ?? raw[snake];
      return value is bool ? value : defaultValue;
    }

    return TenantFeatureConfig(
      community: flag('community', 'community', fallback.community),
      directMessages: flag('directMessages', 'direct_messages', fallback.directMessages),
      calls: flag('calls', 'calls', fallback.calls),
      clubs: flag('clubs', 'clubs', fallback.clubs),
      courses: flag('courses', 'courses', fallback.courses),
    );
  }

  /// Spaces and community posts feed.
  final bool community;

  /// Direct messaging (active only when [community] is also enabled).
  final bool directMessages;

  /// Scheduled community calls.
  final bool calls;

  /// Golf / Tennis / Run club slot bookings.
  final bool clubs;

  /// Course modules.
  final bool courses;

  /// Direct messages require an enabled [community] module.
  bool get directMessagesEnabled => community && directMessages;

  /// Whether [feature] is active for this tenant.
  bool isEnabled(TenantFeature feature) => switch (feature) {
    .community => community,
    .directMessages => directMessagesEnabled,
    .calls => calls,
    .clubs => clubs,
    .courses => courses,
  };

  /// Synced PowerSync tables permitted by the active flags.
  List<String> get syncTables => [
    if (community) 'demo_posts',
    if (directMessagesEnabled) 'demo_direct_messages',
    if (calls) 'demo_calls',
    if (clubs) ...['club_slots', 'club_signups'],
    if (courses) 'course_modules',
  ];

  /// Maps a sync table name back to its controlling [TenantFeature].
  static TenantFeature? featureForTable(String table) => switch (table) {
    'demo_posts' => .community,
    'demo_direct_messages' => .directMessages,
    'demo_calls' => .calls,
    'club_slots' || 'club_signups' => .clubs,
    'course_modules' => .courses,
    _ => null,
  };

  /// Serializes flags cleanly for API responses and debug inspection.
  Map<String, bool> toJson() => {
    'community': community,
    'directMessages': directMessages,
    'calls': calls,
    'clubs': clubs,
    'courses': courses,
  };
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
    this.features = const TenantFeatureConfig(),
  });

  /// Deserializes a [DemoSnapshot] from server JSON.
  factory DemoSnapshot.fromJson(Map<String, dynamic> json) {
    final rawPersonas = (json['personas'] as List<dynamic>? ?? const []);
    final rawPosts = (json['posts'] as List<dynamic>? ?? const []);
    final rawCalls = (json['calls'] as List<dynamic>? ?? const []);
    final flavor = DemoFlavor.fromSlug(json['flavor']?.toString());
    return DemoSnapshot(
      flavor: flavor,
      displayName: (json['displayName'] ?? 'Refuge Demo').toString(),
      personas: [
        for (final item in rawPersonas.whereType<Map<String, dynamic>>())
          DemoPersona.fromJson(item),
      ],
      posts: [
        for (final item in rawPosts.whereType<Map<String, dynamic>>()) DemoPost.fromJson(item),
      ],
      calls: [
        for (final item in rawCalls.whereType<Map<String, dynamic>>()) DemoCall.fromJson(item),
      ],
      features: .fromJson(json['features'], fallback: .forFlavor(flavor.slug)),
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

  /// Per-tenant feature capabilities resolved from the snapshot or flavor defaults.
  final TenantFeatureConfig features;

  /// Returns a copy with an added [post] prepended to the feed.
  DemoSnapshot prependPost(DemoPost post) => DemoSnapshot(
    flavor: flavor,
    displayName: displayName,
    personas: personas,
    posts: [post, ...posts],
    calls: calls,
    isOfflineFallback: isOfflineFallback,
    features: features,
  );
}
