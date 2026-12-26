import 'package:flutter/foundation.dart';

import 'demo_presets.dart';

/// Resolves whether `apps/demo` should launch as a host-driven standalone preset.
class StandaloneEntryConfig {
  /// Creates a resolved standalone entry decision.
  const StandaloneEntryConfig({required this.standaloneMode, this.preset});

  /// Compile-time preset from `--dart-define=DEFAULT_PRESET=`.
  static const compileTimeDefaultPreset = String.fromEnvironment('DEFAULT_PRESET');

  /// Older compile-time preset from `--dart-define=DEMO_STANDALONE_PRESET=`.
  static const compileTimePreset = String.fromEnvironment('DEMO_STANDALONE_PRESET');

  /// Compile-time host prefix from `--dart-define=DEMO_STANDALONE_HOST_PREFIX=`.
  static const compileTimeHostPrefix = String.fromEnvironment(
    'DEMO_STANDALONE_HOST_PREFIX',
    defaultValue: defaultHostPrefix,
  );

  /// Generic dedicated-host prefix used when no override is compiled in.
  static const defaultHostPrefix = 'kpop';

  /// Default standalone preset slug for the generic host prefix.
  static const defaultPresetSlug = 'kpop-club';

  /// True when the shell should force [preset] and hide developer chrome.
  final bool standaloneMode;

  /// Forced preset in standalone mode; null when [standaloneMode] is false.
  final DemoPreset? preset;

  /// Resolves standalone launch from a host prefix and compile-time defines.
  ///
  /// Host matching runs on web, or when [host] / [uri] is passed for tests.
  /// Non-matching hosts leave query-param preset selection unchanged.
  static StandaloneEntryConfig resolve({
    Uri? uri,
    String? host,
    String? standalonePreset,
    String? defaultPreset,
    String? hostPrefix,
    bool? isWeb,
  }) {
    final prefix = (hostPrefix ?? compileTimeHostPrefix).trim().toLowerCase();
    final definePreset = _firstNonEmpty([
      standalonePreset,
      defaultPreset,
      compileTimeDefaultPreset,
      compileTimePreset,
    ]);
    final inspectHost = host != null || uri != null || (isWeb ?? kIsWeb);
    final resolvedHost = (host ?? uri?.host ?? Uri.base.host).trim().toLowerCase();
    final hostMatches = inspectHost && prefix.isNotEmpty && resolvedHost.startsWith(prefix);
    if (definePreset.isEmpty && !hostMatches) {
      return const .new(standaloneMode: false);
    }
    return .new(standaloneMode: true, preset: _standalonePreset(definePreset));
  }

  /// First non-blank value, or an empty string when every candidate is blank.
  static String _firstNonEmpty(List<String?> values) {
    for (final value in values) {
      final trimmed = value?.trim() ?? '';
      if (trimmed.isNotEmpty) return trimmed;
    }
    return '';
  }

  /// Known slug, or [defaultPresetSlug] when the override is empty or unknown.
  static DemoPreset _standalonePreset(String raw) {
    final normalized = raw.trim().toLowerCase();
    if (normalized.isEmpty) return .fromSlug(defaultPresetSlug);
    for (final preset in DemoPreset.values) {
      if (preset.slug == normalized) return preset;
    }
    return .fromSlug(defaultPresetSlug);
  }
}
