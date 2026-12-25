import 'dart:convert';

import 'weekly_rhythm.dart';

final _hexColorPattern = RegExp(r'^#([0-9a-fA-F]{6}|[0-9a-fA-F]{8})$');

/// Core platform permission tiers mapped from tenant role aliases (`#63`, `#79`).
enum SpaceRole {
  /// Billing and workspace owner.
  owner,

  /// Community administrator.
  admin,

  /// Discussion host or moderator.
  moderator,

  /// Standard community participant.
  member,
}

/// Content layout behavior of a [Space].
enum SpaceKind {
  /// Standard multi-author activity feed.
  feed('feed'),

  /// Structured syllabus and lesson playback space.
  courses('courses'),

  /// Low-noise organizer broadcast space.
  announcements('announcements'),

  /// Threaded reflection and conversation space.
  discussion('discussion');

  const SpaceKind(this.wireValue);

  /// Schema wire string.
  final String wireValue;

  /// Parses [raw] or throws a [FormatException].
  static SpaceKind parse(Object? raw) {
    final value = (raw ?? '').toString().trim();
    for (final kind in SpaceKind.values) {
      if (kind.wireValue == value) return kind;
    }
    throw FormatException('Unsupported space kind "$value".');
  }
}

/// Read-access visibility rule for a [Space].
enum SpaceVisibility {
  /// Visible to all signed-in community members.
  members('members'),

  /// Visible only to explicitly invited participants.
  private('private'),

  /// Visible only to roles listed in [Space.allowedRoles].
  roleRestricted('role_restricted');

  const SpaceVisibility(this.wireValue);

  /// Schema wire string.
  final String wireValue;

  /// Parses [raw] or throws a [FormatException].
  static SpaceVisibility parse(Object? raw) {
    final value = (raw ?? '').toString().trim();
    for (final item in SpaceVisibility.values) {
      if (item.wireValue == value) return item;
    }
    throw FormatException('Unsupported space visibility "$value".');
  }
}

/// Authoring rule controlling who can publish top-level posts in a [Space].
enum SpaceWhoCanPost {
  /// All space members can start posts.
  members('members'),

  /// Only owners and administrators can start posts.
  admins('admins'),

  /// Administrators and facilitators/moderators can start posts.
  facilitators('facilitators');

  const SpaceWhoCanPost(this.wireValue);

  /// Schema wire string.
  final String wireValue;

  /// Parses [raw] or throws a [FormatException].
  static SpaceWhoCanPost parse(Object? raw) {
    final value = (raw ?? '').toString().trim();
    for (final item in SpaceWhoCanPost.values) {
      if (item.wireValue == value) return item;
    }
    throw FormatException('Unsupported space whoCanPost "$value".');
  }
}

/// Validated primary and surface hex palette for a tenant (`#63`).
class TenantColors {
  /// Creates [TenantColors].
  const TenantColors({required this.primary, required this.surface});

  /// Parses and validates `#RRGGBB` / `#AARRGGBB` hex colors.
  factory TenantColors.fromJson(Map<String, dynamic> json) {
    final primary = (json['primary'] ?? '').toString().trim();
    final surface = (json['surface'] ?? '').toString().trim();
    if (!_hexColorPattern.hasMatch(primary) || !_hexColorPattern.hasMatch(surface)) {
      throw FormatException(
        'tenant.colors requires valid #RRGGBB hex strings (got primary="$primary", '
        'surface="$surface").',
      );
    }
    return TenantColors(primary: primary, surface: surface);
  }

  /// Primary brand accent hex (`#RRGGBB`).
  final String primary;

  /// Background surface hex (`#RRGGBB`).
  final String surface;

  /// Serializes colors to JSON.
  Map<String, Object?> toJson() => {'primary': primary, 'surface': surface};
}

/// Tenant identity metadata loaded from `tenant_template.schema.json` (`#63`).
class TenantConfig {
  /// Creates a [TenantConfig].
  const TenantConfig({
    required this.slug,
    required this.displayName,
    required this.locale,
    required this.colors,
    this.wordmarkUrl,
  });

  /// Parses and validates a [TenantConfig] from JSON.
  factory TenantConfig.fromJson(Map<String, dynamic> json) {
    final slug = (json['slug'] ?? '').toString().trim();
    final displayName = (json['displayName'] ?? '').toString().trim();
    final locale = (json['locale'] ?? '').toString().trim();
    if (slug.isEmpty || displayName.isEmpty || locale.length < 2) {
      throw const FormatException(
        'tenant requires non-empty slug, displayName, and >=2-char locale.',
      );
    }
    final rawColors = json['colors'];
    if (rawColors is! Map) {
      throw const FormatException('tenant.colors object is required.');
    }
    final rawWordmark = json['wordmarkUrl']?.toString().trim();
    return TenantConfig(
      slug: slug,
      displayName: displayName,
      locale: locale,
      colors: TenantColors.fromJson(Map<String, dynamic>.from(rawColors)),
      wordmarkUrl: (rawWordmark == null || rawWordmark.isEmpty) ? null : rawWordmark,
    );
  }

  /// URL-safe tenant identifier.
  final String slug;

  /// Human-readable community title.
  final String displayName;

  /// BCP-47 locale tag (for example `en-US`).
  final String locale;

  /// Brand color tokens.
  final TenantColors colors;

  /// Optional hosted wordmark image URL.
  final String? wordmarkUrl;

  /// Serializes tenant identity to JSON.
  Map<String, Object?> toJson() => {
    'slug': slug,
    'displayName': displayName,
    'wordmarkUrl': wordmarkUrl,
    'locale': locale,
    'colors': colors.toJson(),
  };
}

/// Per-tenant feature flags enforced across UI, API routes, and sync streams (`#112`, `#63`).
class TenantFeatures {
  /// Creates [TenantFeatures].
  const TenantFeatures({
    required this.community,
    required this.directMessages,
    required this.calls,
    required this.clubs,
    required this.courses,
  });

  /// Parses required boolean flags from JSON.
  factory TenantFeatures.fromJson(Map<String, dynamic> json) => TenantFeatures(
    community: _requireBool(json, 'community'),
    directMessages: _requireBool(json, 'directMessages'),
    calls: _requireBool(json, 'calls'),
    clubs: _requireBool(json, 'clubs'),
    courses: _requireBool(json, 'courses'),
  );

  /// Whether spaces and discussion feeds are enabled.
  final bool community;

  /// Whether 1:1 direct messages are enabled.
  final bool directMessages;

  /// Whether live audio/video huddle rooms are enabled.
  final bool calls;

  /// Whether capacity-capped club slot RSVPs are enabled.
  final bool clubs;

  /// Whether structured courses and lesson media are enabled.
  final bool courses;

  /// Serializes feature toggles to JSON.
  Map<String, Object?> toJson() => {
    'community': community,
    'directMessages': directMessages,
    'calls': calls,
    'clubs': clubs,
    'courses': courses,
  };
}

/// Grouping header for related [Space] entries in a community directory (`#63`).
class SpaceCategory {
  /// Creates a [SpaceCategory].
  const SpaceCategory({
    required this.id,
    required this.slug,
    required this.name,
    required this.position,
  });

  /// Parses a category from `tenant_template.schema.json`.
  factory SpaceCategory.fromJson(Map<String, dynamic> json) {
    final rawKey = json['key'] ?? json['slug'];
    final rawId = json['id'] ?? rawKey;
    final rawName = json['name'];
    final position = json['position'];
    if (rawKey is! String ||
        rawId is! String ||
        rawName is! String ||
        position is! int ||
        position < 0) {
      throw const FormatException(
        'categories items require string key/name and int position >= 0.',
      );
    }
    final key = rawKey.trim();
    final id = rawId.trim();
    final name = rawName.trim();
    if (key.isEmpty || id.isEmpty || name.isEmpty) {
      throw const FormatException('categories items require key, name, and non-negative position.');
    }
    return SpaceCategory(id: id, slug: key, name: name, position: position);
  }

  /// Stable category identifier.
  final String id;

  /// URL/schema key (`key` in `tenant_template.schema.json`).
  final String slug;

  /// Display heading.
  final String name;

  /// Zero-based sort index.
  final int position;

  /// Serializes this category to schema JSON, preserving explicit [id].
  Map<String, Object?> toJson() => {'id': id, 'key': slug, 'name': name, 'position': position};
}

/// Tenant-neutral community space definition (`#63`).
class Space {
  /// Creates a [Space].
  const Space({
    required this.id,
    required this.slug,
    required this.name,
    required this.emoji,
    required this.description,
    required this.kind,
    required this.categoryId,
    required this.position,
    required this.pinned,
    required this.visibility,
    this.whoCanPost = .members,
    this.allowedRoles = const [],
    this.archivedAt,
  });

  /// Parses a [Space] from `tenant_template.schema.json`.
  factory Space.fromJson(Map<String, dynamic> json, {String? tenantSlug}) {
    final rawKey = json['key'] ?? json['slug'];
    final rawName = json['name'];
    final rawEmoji = json['emoji'];
    final rawDescription = json['description'];
    final rawCategory = json['category'] ?? json['categoryId'];
    final position = json['position'];
    final pinned = json['pinned'];
    if (rawKey is! String ||
        rawName is! String ||
        rawEmoji is! String ||
        rawDescription is! String ||
        rawCategory is! String ||
        position is! int ||
        position < 0 ||
        pinned is! bool) {
      throw FormatException('Invalid space definition for key="$rawKey".');
    }
    final key = rawKey.trim();
    final fallbackId = tenantSlug == null ? key : '$tenantSlug:$key';
    final id = switch (json['id']) {
      null => fallbackId.trim(),
      final String value => value.trim(),
      final other => throw FormatException(
        'space.id must be a string for key="$key" (got "$other").',
      ),
    };
    final name = rawName.trim();
    final emoji = rawEmoji.trim();
    final description = rawDescription.trim();
    final category = rawCategory.trim();
    if (key.isEmpty ||
        id.isEmpty ||
        name.isEmpty ||
        emoji.isEmpty ||
        description.isEmpty ||
        category.isEmpty) {
      throw FormatException('Invalid space definition for key="$key".');
    }
    final rawWhoCanPost = json['whoCanPost'];
    if (rawWhoCanPost is! String) {
      throw FormatException('space.whoCanPost is required and must be a string for key="$key".');
    }
    final allowedRoles = <String>[];
    if (json.containsKey('allowedRoles') && json['allowedRoles'] != null) {
      final rawAllowed = json['allowedRoles'];
      if (rawAllowed is! List<dynamic>) {
        throw FormatException('space.allowedRoles must be an array of strings for key="$key".');
      }
      for (final role in rawAllowed) {
        if (role is! String || role.trim().isEmpty) {
          throw const FormatException('space.allowedRoles entries must be non-empty strings.');
        }
        allowedRoles.add(role.trim());
      }
    }
    final archivedRaw = switch (json['archivedAt']) {
      null => null,
      final String value => value.trim(),
      final other => throw FormatException(
        'space.archivedAt must be an ISO-8601 string or null for key="$key" (got "$other").',
      ),
    };
    return Space(
      id: id,
      slug: key,
      name: name,
      emoji: emoji,
      description: description,
      kind: SpaceKind.parse(json['kind']),
      categoryId: category,
      position: position,
      pinned: pinned,
      visibility: SpaceVisibility.parse(json['visibility']),
      whoCanPost: SpaceWhoCanPost.parse(rawWhoCanPost),
      allowedRoles: List.unmodifiable(allowedRoles),
      archivedAt: (archivedRaw == null || archivedRaw.isEmpty)
          ? null
          : DateTime.parse(archivedRaw).toUtc(),
    );
  }

  /// Stable space identifier (`<tenant>:<key>` by default).
  final String id;

  /// URL/schema key (`key` in `tenant_template.schema.json`).
  final String slug;

  /// Display title.
  final String name;

  /// Leading emoji icon.
  final String emoji;

  /// Short calm summary of the space's purpose.
  final String description;

  /// Layout kind.
  final SpaceKind kind;

  /// Parent [SpaceCategory.slug] / [SpaceCategory.id].
  final String categoryId;

  /// Zero-based sort order within the directory.
  final int position;

  /// Whether this space pins to the top of the directory.
  final bool pinned;

  /// Read-access visibility tier.
  final SpaceVisibility visibility;

  /// Top-level post authoring tier.
  final SpaceWhoCanPost whoCanPost;

  /// Optional tenant role keys permitted when [visibility] is [SpaceVisibility.roleRestricted].
  final List<String> allowedRoles;

  /// Optional UTC archive timestamp; non-null hides the space from default listings.
  final DateTime? archivedAt;

  /// Whether this space is currently archived.
  bool get isArchived => archivedAt != null;

  /// Returns a copy with updated fields.
  Space copyWith({
    String? id,
    String? name,
    String? emoji,
    String? description,
    int? position,
    bool? pinned,
    DateTime? archivedAt,
    bool clearArchivedAt = false,
  }) => Space(
    id: id ?? this.id,
    slug: slug,
    name: name ?? this.name,
    emoji: emoji ?? this.emoji,
    description: description ?? this.description,
    kind: kind,
    categoryId: categoryId,
    position: position ?? this.position,
    pinned: pinned ?? this.pinned,
    visibility: visibility,
    whoCanPost: whoCanPost,
    allowedRoles: allowedRoles,
    archivedAt: clearArchivedAt ? null : (archivedAt ?? this.archivedAt),
  );

  /// Serializes this space to schema-valid JSON.
  Map<String, Object?> toJson() => {
    'id': id,
    'key': slug,
    'name': name,
    'emoji': emoji,
    'description': description,
    'kind': kind.wireValue,
    'category': categoryId,
    'visibility': visibility.wireValue,
    'whoCanPost': whoCanPost.wireValue,
    if (allowedRoles.isNotEmpty) 'allowedRoles': allowedRoles,
    'pinned': pinned,
    'position': position,
    if (archivedAt != null) 'archivedAt': archivedAt!.toUtc().toIso8601String(),
  };
}

/// Ordered categories and spaces produced by [TenantTemplate.applyTo].
class AppliedTenantPack {
  /// Creates an [AppliedTenantPack].
  const AppliedTenantPack({required this.tenant, required this.categories, required this.spaces});

  /// Target tenant identity.
  final TenantConfig tenant;

  /// Categories ordered by [SpaceCategory.position] ascending.
  final List<SpaceCategory> categories;

  /// Spaces ordered pinned-first, then [Space.position] ascending.
  final List<Space> spaces;
}

/// Storage-agnostic port for listing and mutating tenant spaces (`#63`).
abstract class SpaceRepository {
  /// Lists spaces for [tenantSlug], excluding archived spaces unless [includeArchived] is true.
  Future<List<Space>> list(String tenantSlug, {bool includeArchived = false});

  /// Streams live space updates for [tenantSlug].
  Stream<List<Space>> watch(String tenantSlug, {bool includeArchived = false});

  /// Persists a newly created [space].
  Future<Space> create(String tenantSlug, Space space);

  /// Persists edits to an existing [space].
  Future<Space> update(String tenantSlug, Space space);

  /// Soft-archives [spaceId] at [archivedAtUtc].
  Future<void> archive(String tenantSlug, String spaceId, {DateTime? archivedAtUtc});

  /// Updates [Space.position] according to [orderedSpaceIds].
  Future<void> reorder(String tenantSlug, List<String> orderedSpaceIds);
}

/// Validated `tenant_template.schema.json` pack loader and applier (`#62`, `#63`, `#157`).
class TenantTemplate {
  /// Creates a [TenantTemplate].
  const TenantTemplate({
    required this.schemaVersion,
    required this.tenant,
    required this.features,
    required this.roleAliases,
    required this.categories,
    required this.spaces,
    this.seedPack,
    this.weeklyRhythm,
  });

  /// Parses and validates a [TenantTemplate] from a raw JSON string.
  factory TenantTemplate.fromJsonString(String rawJson) {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map) {
      throw const FormatException('Tenant template root must be a JSON object.');
    }
    return TenantTemplate.fromJson(Map<String, dynamic>.from(decoded));
  }

  /// Parses and validates a [TenantTemplate] against `tenant_template.schema.json` v1.
  factory TenantTemplate.fromJson(Map<String, dynamic> json) {
    if (json['schemaVersion'] != 1) {
      throw FormatException('Unsupported schemaVersion "${json['schemaVersion']}" (expected 1).');
    }
    final rawTenant = json['tenant'];
    final rawFeatures = json['features'];
    final rawRoles = json['roles'];
    final rawCategories = json['categories'];
    final rawSpaces = json['spaces'];
    if (rawTenant is! Map ||
        rawFeatures is! Map ||
        rawRoles is! Map ||
        rawCategories is! List ||
        rawSpaces is! List ||
        rawSpaces.isEmpty) {
      throw const FormatException(
        'Tenant template requires tenant, features, roles, categories, and >=1 spaces.',
      );
    }
    final tenant = TenantConfig.fromJson(Map<String, dynamic>.from(rawTenant));
    final features = TenantFeatures.fromJson(Map<String, dynamic>.from(rawFeatures));
    final roleAliases = <String, String>{};
    for (final entry in rawRoles.entries) {
      final rawKey = entry.key;
      final rawValue = entry.value;
      if (rawKey is! String || rawValue is! String) {
        throw const FormatException('roles keys and values must be strings.');
      }
      final roleKey = rawKey.trim();
      final roleLabel = rawValue.trim();
      if (roleKey.isEmpty || roleLabel.isEmpty) {
        throw const FormatException('roles entries require non-empty string keys and values.');
      }
      roleAliases[roleKey] = roleLabel;
    }
    final categories = <SpaceCategory>[
      for (final item in rawCategories)
        if (item is Map)
          SpaceCategory.fromJson(Map<String, dynamic>.from(item))
        else
          throw const FormatException('Each categories entry must be an object.'),
    ];
    final spaces = <Space>[
      for (final item in rawSpaces)
        if (item is Map)
          Space.fromJson(Map<String, dynamic>.from(item), tenantSlug: tenant.slug)
        else
          throw const FormatException('Each spaces entry must be an object.'),
    ];
    final hasWeeklyRhythm = json.containsKey('weekly_rhythm') || json.containsKey('weeklyRhythm');
    final rawRhythm = json['weekly_rhythm'] ?? json['weeklyRhythm'];
    if (hasWeeklyRhythm && rawRhythm is! Map) {
      throw const FormatException('weekly_rhythm must be a JSON object when provided.');
    }
    final weeklyRhythm = rawRhythm is Map
        ? WeeklyRhythmConfig.fromJson(Map<String, dynamic>.from(rawRhythm))
        : null;
    final seedPack = switch (json['seedPack']) {
      null => null,
      final String value => value.trim(),
      final other => throw FormatException('seedPack must be a string or null (got "$other").'),
    };
    return TenantTemplate(
      schemaVersion: 1,
      tenant: tenant,
      features: features,
      roleAliases: Map.unmodifiable(roleAliases),
      categories: List.unmodifiable(categories),
      spaces: List.unmodifiable(spaces),
      seedPack: (seedPack == null || seedPack.isEmpty) ? null : seedPack,
      weeklyRhythm: weeklyRhythm,
    );
  }

  /// Schema version (`1`).
  final int schemaVersion;

  /// Tenant identity and colors.
  final TenantConfig tenant;

  /// Enabled platform modules.
  final TenantFeatures features;

  /// Per-tenant display labels for roles.
  final Map<String, String> roleAliases;

  /// Directory categories.
  final List<SpaceCategory> categories;

  /// Initial spaces declared in the template.
  final List<Space> spaces;

  /// Optional seed fixture identifier.
  final String? seedPack;

  /// Optional weekly focus card configuration (`#157`).
  final WeeklyRhythmConfig? weeklyRhythm;

  /// Produces deterministic sorted categories and spaces to provision (`#63`).
  ///
  /// When [targetTenant] has a different [TenantConfig.slug], spaces whose [Space.id]
  /// starts with the source tenant prefix (`<sourceSlug>:`) are rebound to `<targetSlug>:<slug>`.
  AppliedTenantPack applyTo({TenantConfig? targetTenant, bool includeArchived = false}) {
    final destination = targetTenant ?? tenant;
    final rebindPrefix = destination.slug != tenant.slug ? '${tenant.slug}:' : null;
    final orderedCategories = [...categories]..sort((a, b) => a.position.compareTo(b.position));
    final orderedSpaces =
        [
          for (final space in spaces)
            if (includeArchived || !space.isArchived)
              rebindPrefix != null && space.id.startsWith(rebindPrefix)
                  ? space.copyWith(id: '${destination.slug}:${space.slug}')
                  : space,
        ]..sort((a, b) {
          if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
          final byPos = a.position.compareTo(b.position);
          return byPos != 0 ? byPos : a.slug.compareTo(b.slug);
        });
    return AppliedTenantPack(
      tenant: destination,
      categories: List.unmodifiable(orderedCategories),
      spaces: List.unmodifiable(orderedSpaces),
    );
  }

  /// Serializes this template back to schema-valid JSON.
  Map<String, Object?> toJson() => {
    'schemaVersion': schemaVersion,
    'tenant': tenant.toJson(),
    'features': features.toJson(),
    'roles': roleAliases,
    'categories': [for (final category in categories) category.toJson()],
    'spaces': [for (final space in spaces) space.toJson()],
    'seedPack': seedPack,
    if (weeklyRhythm != null) 'weekly_rhythm': weeklyRhythm!.toJson(),
  };
}

/// First built-in tenant-neutral `maker` community template (`#63`).
const makerTenantTemplate = TenantTemplate(
  schemaVersion: 1,
  tenant: TenantConfig(
    slug: 'maker',
    displayName: 'Harbor Maker Collective',
    locale: 'en-US',
    colors: TenantColors(primary: '#0F766E', surface: '#F8FAFC'),
  ),
  features: TenantFeatures(
    community: true,
    directMessages: true,
    calls: false,
    clubs: false,
    courses: false,
  ),
  roleAliases: {'admin': 'Steward', 'moderator': 'Shop Host', 'member': 'Maker'},
  categories: [SpaceCategory(id: 'commons', slug: 'commons', name: 'Commons', position: 0)],
  spaces: [
    Space(
      id: 'maker:show-and-tell',
      slug: 'show-and-tell',
      name: 'Show & Tell',
      emoji: '🛠️',
      description: 'Finished builds, workbench photos, and lessons learned.',
      kind: .feed,
      categoryId: 'commons',
      position: 0,
      pinned: true,
      visibility: .members,
      whoCanPost: .members,
    ),
    Space(
      id: 'maker:introductions',
      slug: 'introductions',
      name: 'Introductions',
      emoji: '👋',
      description: 'Say hello and share what you enjoy making.',
      kind: .discussion,
      categoryId: 'commons',
      position: 1,
      pinned: false,
      visibility: .members,
      whoCanPost: .members,
    ),
    Space(
      id: 'maker:announcements',
      slug: 'announcements',
      name: 'Announcements',
      emoji: '📣',
      description: 'Open-shop hours, tool maintenance, and schedule updates.',
      kind: .announcements,
      categoryId: 'commons',
      position: 2,
      pinned: false,
      visibility: .members,
      whoCanPost: .admins,
    ),
  ],
  seedPack: 'maker-neutral-v1',
);

bool _requireBool(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is bool) return value;
  throw FormatException('features.$key must be a boolean (got "$value").');
}
