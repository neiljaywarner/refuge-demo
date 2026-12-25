import 'dart:convert';
import 'dart:math' as math;

final _slugPattern = RegExp(r'^[a-z0-9]+(?:-[a-z0-9]+)*$');
final _hexPattern = RegExp(r'^#[0-9a-fA-F]{6}$');

/// Named calm theme palettes verified to meet WCAG AA contrast (>= 4.5:1) (`#167`).
const Map<String, ({String primary, String surface})> namedCalmPalettes = {
  'calm-teal': (primary: '#0F766E', surface: '#F8FAFC'),
  'lakeside-blue': (primary: '#1D4ED8', surface: '#F8FAFC'),
  'fairway-green': (primary: '#15803D', surface: '#F8FAFC'),
  'warm-slate': (primary: '#334155', surface: '#FAF8F5'),
  'monastic-dark': (primary: '#E2E8F0', surface: '#0F172A'),
};

/// Supported recurring weekly rhythm kinds matching `tenant_template.schema.json`.
const List<String> supportedRhythmKinds = [
  'study_episode',
  'pace_schedule',
  'tee_sheet',
  'watch_party',
];

/// Minimum WCAG 2.1 contrast ratio required between primary text/accent and surface.
const double minWcagContrastRatio = 4.5;

/// Thrown when community pack inputs or generated output fail schema, contrast, or leak checks.
final class CommunityPackValidationException implements Exception {
  /// Creates a [CommunityPackValidationException] with a clear diagnostic [message].
  const CommunityPackValidationException(this.message);

  /// Human-readable validation error explanation.
  final String message;

  @override
  String toString() => message;
}

/// Validated CLI inputs for generating a tenant `template.json` pack (`#167`, `#159`).
final class CommunityPackOptions {
  /// Creates validated [CommunityPackOptions].
  const CommunityPackOptions({
    required this.slug,
    required this.displayName,
    required this.primaryHex,
    required this.surfaceHex,
    required this.rhythmKind,
    this.outputPath,
    this.writeToStdout = false,
  });

  /// Parses `--slug`, `--name`, `--palette`, `--rhythm`, `--out`, and `--stdout` arguments.
  factory CommunityPackOptions.fromArgs(List<String> args) {
    String? slug;
    String? name;
    var palette = 'calm-teal';
    var rhythm = 'study_episode';
    String? outPath;
    var writeToStdout = false;

    for (var i = 0; i < args.length; i++) {
      final arg = args[i];
      if (arg == '--stdout') {
        writeToStdout = true;
        continue;
      }
      if (arg == '--slug' ||
          arg == '--name' ||
          arg == '--palette' ||
          arg == '--rhythm' ||
          arg == '--out') {
        if (i + 1 >= args.length) {
          throw CommunityPackValidationException('Missing value after "$arg".');
        }
        final value = args[++i].trim();
        switch (arg) {
          case '--slug':
            slug = value.toLowerCase();
          case '--name':
            name = value;
          case '--palette':
            palette = value;
          case '--rhythm':
            rhythm = value.toLowerCase();
          case '--out':
            outPath = value;
        }
        continue;
      }
      throw CommunityPackValidationException('Unknown argument "$arg".');
    }

    if (slug == null || !_slugPattern.hasMatch(slug)) {
      throw const CommunityPackValidationException(
        '--slug is required and must be lowercase kebab-case (e.g. "lakeside-runners").',
      );
    }
    if (name == null || name.isEmpty) {
      throw const CommunityPackValidationException('--name is required and must be non-empty.');
    }
    if (!supportedRhythmKinds.contains(rhythm)) {
      throw CommunityPackValidationException(
        'Unsupported --rhythm "$rhythm". Expected one of: ${supportedRhythmKinds.join(', ')}.',
      );
    }

    final colors = resolvePalette(palette);
    return .new(
      slug: slug,
      displayName: name,
      primaryHex: colors.primary,
      surfaceHex: colors.surface,
      rhythmKind: rhythm,
      outputPath: outPath,
      writeToStdout: writeToStdout,
    );
  }

  /// Lowercase kebab-case tenant slug.
  final String slug;

  /// Human-readable community display name.
  final String displayName;

  /// Primary brand/text hex color (`#RRGGBB`).
  final String primaryHex;

  /// Background surface hex color (`#RRGGBB`).
  final String surfaceHex;

  /// Weekly rhythm wire kind (`study_episode`, `pace_schedule`, `tee_sheet`, or `watch_party`).
  final String rhythmKind;

  /// Optional destination path; defaults to `tenants/<slug>/template.json` when null.
  final String? outputPath;

  /// Whether to print JSON to stdout instead of writing a file.
  final bool writeToStdout;
}

/// Resolves a named calm palette or custom `#RRGGBB,#RRGGBB` pair.
({String primary, String surface}) resolvePalette(String raw) {
  final trimmed = raw.trim();
  final preset = namedCalmPalettes[trimmed.toLowerCase()];
  if (preset != null) return preset;

  final parts = trimmed.split(',').map((item) => item.trim()).toList();
  if (parts.length == 2 && _hexPattern.hasMatch(parts[0]) && _hexPattern.hasMatch(parts[1])) {
    return (primary: parts[0].toUpperCase(), surface: parts[1].toUpperCase());
  }
  throw CommunityPackValidationException(
    'Invalid --palette "$raw". Use a preset (${namedCalmPalettes.keys.join(', ')}) '
    'or a "#RRGGBB,#RRGGBB" primary,surface pair.',
  );
}

/// Computes the WCAG 2.1 contrast ratio between two `#RRGGBB` hex colors.
double wcagContrastRatio(String foregroundHex, String backgroundHex) {
  final l1 = _relativeLuminance(foregroundHex);
  final l2 = _relativeLuminance(backgroundHex);
  final lighter = math.max(l1, l2);
  final darker = math.min(l1, l2);
  return (lighter + 0.05) / (darker + 0.05);
}

double _relativeLuminance(String hex) {
  if (!_hexPattern.hasMatch(hex)) {
    throw CommunityPackValidationException('Expected #RRGGBB hex color, got "$hex".');
  }
  final r = _linearizeChannel(.parse(hex.substring(1, 3), radix: 16));
  final g = _linearizeChannel(.parse(hex.substring(3, 5), radix: 16));
  final b = _linearizeChannel(.parse(hex.substring(5, 7), radix: 16));
  return 0.2126 * r + 0.7152 * g + 0.0722 * b;
}

double _linearizeChannel(int channel) {
  final srgb = channel / 255.0;
  return srgb <= 0.04045 ? srgb / 12.92 : math.pow((srgb + 0.055) / 1.055, 2.4).toDouble();
}

final List<({String label, RegExp pattern})> _leakRules = [
  (label: 'Northstar demo brand token', pattern: .new(r'\bnorthstar\b', caseSensitive: false)),
  (
    label: 'Maker Collective demo brand token',
    pattern: .new(r'maker\s+collective', caseSensitive: false),
  ),
  (label: 'Maker seed space token', pattern: .new(r'show\s*&\s*tell', caseSensitive: false)),
  (label: 'Maker seedPack token', pattern: .new(r'neutral-maker-v1', caseSensitive: false)),
  (label: 'Auxano tenant token', pattern: .new(r'\bauxano\b', caseSensitive: false)),
  (label: 'BEMA tenant token', pattern: .new(r'\bbema(?:demo)?\b', caseSensitive: false)),
  (
    label: 'Push or secret key material',
    pattern: .new(r'(?:fcm_server_key|apns_key|sk_live_|whsec_|private_key)', caseSensitive: false),
  ),
  (
    label: 'Email address / PII token',
    pattern: .new(r'\b[a-z0-9._%+-]+@[a-z0-9.-]+\.[a-z]{2,}\b', caseSensitive: false),
  ),
];

/// Recursively collects decoded strings in [value] and checks them against leak rules (`#200`).
List<String> findCrossTenantLeakViolationsInValue(Object? value) {
  final strings = <String>[];
  void collect(Object? node) {
    if (node is String) {
      strings.add(node);
    } else if (node is List<Object?>) {
      for (final item in node) {
        collect(item);
      }
    } else if (node is Map<Object?, Object?>) {
      for (final entry in node.entries) {
        collect(entry.key);
        collect(entry.value);
      }
    }
  }

  collect(value);
  final violations = <String>{};
  for (final text in strings) {
    for (final rule in _leakRules) {
      if (rule.pattern.hasMatch(text)) violations.add(rule.label);
    }
  }
  return violations.toList();
}

/// Returns any cross-tenant brand, push-key, or PII leak violations found in [jsonText].
///
/// Decodes JSON first when valid so embedded control characters (such as `\n`) are scanned as
/// real whitespace before JSON escaping (`#200`).
List<String> findCrossTenantLeakViolations(String jsonText) {
  try {
    return findCrossTenantLeakViolationsInValue(jsonDecode(jsonText));
  } on FormatException {
    return [
      for (final rule in _leakRules)
        if (rule.pattern.hasMatch(jsonText)) rule.label,
    ];
  }
}

/// Generated community pack payload together with its verified WCAG contrast ratio.
final class GeneratedCommunityPack {
  /// Creates a [GeneratedCommunityPack].
  const GeneratedCommunityPack({
    required this.template,
    required this.formattedJson,
    required this.contrastRatio,
  });

  /// Schema-valid tenant template map.
  final Map<String, Object?> template;

  /// Pretty-printed JSON representation with trailing newline.
  final String formattedJson;

  /// Verified WCAG 2.1 contrast ratio between primary and surface colors.
  final double contrastRatio;
}

/// Generates, contrast-checks, and leak-checks a schema-valid `template.json` pack (`#167`).
GeneratedCommunityPack generateCommunityPack(CommunityPackOptions options) {
  final ratio = wcagContrastRatio(options.primaryHex, options.surfaceHex);
  if (ratio < minWcagContrastRatio) {
    throw CommunityPackValidationException(
      'WCAG contrast ratio ${ratio.toStringAsFixed(2)}:1 for ${options.primaryHex} on '
      '${options.surfaceHex} is below the required '
      '${minWcagContrastRatio.toStringAsFixed(1)}:1 minimum.',
    );
  }

  final template = _buildTemplateMap(options);
  final leaks = findCrossTenantLeakViolationsInValue(template);
  if (leaks.isNotEmpty) {
    throw CommunityPackValidationException(
      'Cross-tenant leak guard rejected generated pack: ${leaks.join('; ')}.',
    );
  }

  final formatted = '${const JsonEncoder.withIndent('  ').convert(template)}\n';
  return .new(template: template, formattedJson: formatted, contrastRatio: ratio);
}

Map<String, Object?> _buildTemplateMap(CommunityPackOptions options) {
  final rhythmMeta = _rhythmMetadata(options.rhythmKind, options.displayName);
  return {
    'schemaVersion': 1,
    'tenant': {
      'slug': options.slug,
      'displayName': options.displayName,
      'wordmarkUrl': null,
      'locale': 'en-US',
      'colors': {'primary': options.primaryHex, 'surface': options.surfaceHex},
    },
    'features': rhythmMeta.features,
    'roles': {'admin': 'Organizer', 'moderator': 'Host', 'member': 'Member'},
    'categories': [
      {'key': 'community', 'name': 'Community', 'position': 0},
      {'key': 'rhythm', 'name': rhythmMeta.categoryName, 'position': 1},
    ],
    'spaces': [
      {
        'key': 'announcements',
        'name': 'Announcements',
        'emoji': '📣',
        'description': 'Calm weekly updates and schedule notes from organizers.',
        'kind': 'announcements',
        'category': 'community',
        'visibility': 'members',
        'whoCanPost': 'admins',
        'pinned': true,
        'position': 0,
      },
      {
        'key': 'introductions',
        'name': 'Introductions',
        'emoji': '👋',
        'description': 'Say hello and meet fellow members.',
        'kind': 'discussion',
        'category': 'community',
        'visibility': 'members',
        'whoCanPost': 'members',
        'pinned': false,
        'position': 1,
      },
      {
        'key': 'general',
        'name': 'General',
        'emoji': '💬',
        'description': 'Everyday updates, photos, and quick questions.',
        'kind': 'feed',
        'category': 'community',
        'visibility': 'members',
        'whoCanPost': 'members',
        'pinned': true,
        'position': 2,
      },
      {
        'key': rhythmMeta.spaceKey,
        'name': rhythmMeta.spaceName,
        'emoji': rhythmMeta.spaceEmoji,
        'description': rhythmMeta.spaceDescription,
        'kind': rhythmMeta.spaceKind,
        'category': 'rhythm',
        'visibility': 'members',
        'whoCanPost': 'members',
        'pinned': true,
        'position': 3,
      },
    ],
    'seedPack': null,
    'weekly_rhythm': {
      'provenanceId': 'system:${options.slug}-weekly-rhythm',
      'kind': options.rhythmKind,
      'title': rhythmMeta.rhythmTitle,
      'summary': rhythmMeta.rhythmSummary,
      'weekday': rhythmMeta.weekday,
      'hourUtc': rhythmMeta.hourUtc,
      'minuteUtc': rhythmMeta.minuteUtc,
      'ctaLabel': rhythmMeta.ctaLabel,
    },
  };
}

({
  String categoryName,
  String spaceKey,
  String spaceName,
  String spaceEmoji,
  String spaceDescription,
  String spaceKind,
  String rhythmTitle,
  String rhythmSummary,
  int weekday,
  int hourUtc,
  int minuteUtc,
  String ctaLabel,
  Map<String, bool> features,
})
_rhythmMetadata(String kind, String displayName) => switch (kind) {
  'pace_schedule' => (
    categoryName: 'Weekly Runs',
    spaceKey: 'pace-groups',
    spaceName: 'Pace Groups',
    spaceEmoji: '🏃',
    spaceDescription: 'Weekly pace rosters, trail conditions, and route check-ins.',
    spaceKind: 'feed',
    rhythmTitle: '$displayName Weekly Group Run',
    rhythmSummary: 'Pick a pace group and check the trailhead meetup note before race-day start.',
    weekday: DateTime.saturday,
    hourUtc: 13,
    minuteUtc: 0,
    ctaLabel: 'RSVP Going',
    features: {
      'community': true,
      'directMessages': true,
      'calls': false,
      'clubs': true,
      'courses': false,
    },
  ),
  'tee_sheet' => (
    categoryName: 'League Play',
    spaceKey: 'tee-sheet',
    spaceName: 'Tee Sheet',
    spaceEmoji: '⛳',
    spaceDescription: 'Weekly foursome openings, pairings, and course updates.',
    spaceKind: 'feed',
    rhythmTitle: '$displayName Weekly Tee Sheet',
    rhythmSummary: 'Reserve a spot in this week’s foursomes before pairings lock.',
    weekday: DateTime.sunday,
    hourUtc: 13,
    minuteUtc: 30,
    ctaLabel: 'Claim Spot',
    features: {
      'community': true,
      'directMessages': true,
      'calls': false,
      'clubs': true,
      'courses': false,
    },
  ),
  'watch_party' => (
    categoryName: 'Live Gatherings',
    spaceKey: 'watch-party',
    spaceName: 'Watch Party',
    spaceEmoji: '🎬',
    spaceDescription: 'Countdown threads, listening notes, and post-show reactions.',
    spaceKind: 'discussion',
    rhythmTitle: '$displayName Weekly Watch Party',
    rhythmSummary: 'Join the weekly premiere countdown and share calm spoiler-free reactions.',
    weekday: DateTime.friday,
    hourUtc: 23,
    minuteUtc: 0,
    ctaLabel: 'RSVP Going',
    features: {
      'community': true,
      'directMessages': true,
      'calls': true,
      'clubs': false,
      'courses': false,
    },
  ),
  _ => (
    categoryName: 'Weekly Study',
    spaceKey: 'weekly-study',
    spaceName: 'Weekly Study',
    spaceEmoji: '📖',
    spaceDescription: 'Weekly prompts, shared reading notes, and quiet reflections.',
    spaceKind: 'courses',
    rhythmTitle: '$displayName Weekly Discussion',
    rhythmSummary: 'Read this week’s short prompt and share one takeaway before we gather.',
    weekday: DateTime.thursday,
    hourUtc: 23,
    minuteUtc: 30,
    ctaLabel: 'RSVP Going',
    features: {
      'community': true,
      'directMessages': true,
      'calls': true,
      'clubs': false,
      'courses': true,
    },
  ),
};
