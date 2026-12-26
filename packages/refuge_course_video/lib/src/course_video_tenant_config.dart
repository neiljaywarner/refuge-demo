import 'package:flutter/foundation.dart';
import 'package:refuge_course_video/src/course_video_urls.dart';

/// Calm-media defaults shared by every tenant unless overridden.
@immutable
class CourseVideoCalmDefaults {
  /// Creates calm-media defaults. Autoplay stays off unless a tenant opts in.
  const CourseVideoCalmDefaults({
    this.autoplay = false,
    this.startMuted = true,
    this.showPoster = true,
    this.captionsPreferred = true,
  });

  /// Whether playback starts without a tap. Defaults to false.
  final bool autoplay;

  /// Whether the player starts muted.
  final bool startMuted;

  /// Whether the poster or thumbnail is shown before play.
  final bool showPoster;

  /// Whether captions are preferred when a track exists.
  final bool captionsPreferred;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CourseVideoCalmDefaults &&
          autoplay == other.autoplay &&
          startMuted == other.startMuted &&
          showPoster == other.showPoster &&
          captionsPreferred == other.captionsPreferred;

  @override
  int get hashCode => Object.hash(autoplay, startMuted, showPoster, captionsPreferred);
}

/// Labels a tenant may override. Defaults stay generic.
@immutable
class CourseVideoCopy {
  /// Creates player labels.
  const CourseVideoCopy({
    this.title = 'Lesson video',
    this.playLabel = 'Play',
    this.playSemantics = 'Play lesson video',
    this.playingMessage = 'Playing lesson video',
    this.fallbackMessage = 'Video is unavailable until a playback source is configured.',
    this.previewPlaceholderMessage = 'Lesson video preview',
    this.offlinePreviewMessage = 'Preview unavailable offline',
    this.disabledMessage = 'Course video is turned off.',
  });

  /// Card heading.
  final String title;

  /// Play button label.
  final String playLabel;

  /// Play button semantics label.
  final String playSemantics;

  /// Copy shown after Play when a source is configured.
  final String playingMessage;

  /// Unconfigured and offline fallback copy.
  final String fallbackMessage;

  /// Neutral copy shown when no thumbnail exists or while it is loading.
  final String previewPlaceholderMessage;

  /// Copy shown when the thumbnail cannot load.
  final String offlinePreviewMessage;

  /// Copy shown when this tenant has course video disabled.
  final String disabledMessage;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CourseVideoCopy &&
          title == other.title &&
          playLabel == other.playLabel &&
          playSemantics == other.playSemantics &&
          playingMessage == other.playingMessage &&
          fallbackMessage == other.fallbackMessage &&
          previewPlaceholderMessage == other.previewPlaceholderMessage &&
          offlinePreviewMessage == other.offlinePreviewMessage &&
          disabledMessage == other.disabledMessage;

  @override
  int get hashCode => Object.hash(
    title,
    playLabel,
    playSemantics,
    playingMessage,
    fallbackMessage,
    previewPlaceholderMessage,
    offlinePreviewMessage,
    disabledMessage,
  );
}

/// Per-tenant course video settings. Instances are immutable and slug-keyed.
@immutable
class CourseVideoTenantConfig {
  /// Creates tenant video settings. Invalid slugs or hosts throw [ArgumentError].
  factory CourseVideoTenantConfig({
    required String tenantSlug,
    bool enabled = false,
    String? playbackHost,
    String? thumbnailHost,
    CourseVideoCalmDefaults calm = const CourseVideoCalmDefaults(),
    CourseVideoCopy copy = const CourseVideoCopy(),
  }) {
    final slug = sanitizeCourseVideoTenantSlug(tenantSlug);
    if (slug == null) {
      throw ArgumentError.value(tenantSlug, 'tenantSlug', 'invalid tenant slug');
    }
    final playback = playbackHost == null ? null : sanitizeCourseVideoHost(playbackHost);
    if (playbackHost != null && playback == null) {
      throw ArgumentError.value(playbackHost, 'playbackHost', 'invalid playback host');
    }
    final thumbnail = thumbnailHost == null ? null : sanitizeCourseVideoHost(thumbnailHost);
    if (thumbnailHost != null && thumbnail == null) {
      throw ArgumentError.value(thumbnailHost, 'thumbnailHost', 'invalid thumbnail host');
    }
    return CourseVideoTenantConfig._(
      tenantSlug: slug,
      enabled: enabled,
      playbackHost: playback,
      thumbnailHost: thumbnail,
      calm: calm,
      copy: copy,
    );
  }

  const CourseVideoTenantConfig._({
    required this.tenantSlug,
    required this.enabled,
    required this.playbackHost,
    required this.thumbnailHost,
    required this.calm,
    required this.copy,
  });

  /// Tenant this configuration belongs to.
  final String tenantSlug;

  /// When false, [CourseVideoFeatureGate] builds no runtime.
  final bool enabled;

  /// Optional playback hostname override. Vendor defaults stay in the adapter.
  final String? playbackHost;

  /// Optional thumbnail hostname override.
  final String? thumbnailHost;

  /// Calm-media defaults for this tenant.
  final CourseVideoCalmDefaults calm;

  /// Player labels for this tenant.
  final CourseVideoCopy copy;

  /// Returns a copy with the given fields replaced. The slug stays the same.
  CourseVideoTenantConfig copyWith({
    bool? enabled,
    String? playbackHost,
    String? thumbnailHost,
    CourseVideoCalmDefaults? calm,
    CourseVideoCopy? copy,
  }) => CourseVideoTenantConfig(
    tenantSlug: tenantSlug,
    enabled: enabled ?? this.enabled,
    playbackHost: playbackHost ?? this.playbackHost,
    thumbnailHost: thumbnailHost ?? this.thumbnailHost,
    calm: calm ?? this.calm,
    copy: copy ?? this.copy,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CourseVideoTenantConfig &&
          tenantSlug == other.tenantSlug &&
          enabled == other.enabled &&
          playbackHost == other.playbackHost &&
          thumbnailHost == other.thumbnailHost &&
          calm == other.calm &&
          copy == other.copy;

  @override
  int get hashCode => Object.hash(tenantSlug, enabled, playbackHost, thumbnailHost, calm, copy);
}

/// Looks up immutable tenant configs by slug so tenants cannot share settings.
class CourseVideoTenantRegistry {
  /// Creates a registry. Duplicate slugs throw [ArgumentError].
  factory CourseVideoTenantRegistry(Iterable<CourseVideoTenantConfig> configs) {
    final bySlug = <String, CourseVideoTenantConfig>{};
    for (final config in configs) {
      if (bySlug.containsKey(config.tenantSlug)) {
        throw ArgumentError.value(config.tenantSlug, 'tenantSlug', 'duplicate tenant slug');
      }
      bySlug[config.tenantSlug] = config;
    }
    return CourseVideoTenantRegistry._(Map.unmodifiable(bySlug));
  }

  const CourseVideoTenantRegistry._(this._bySlug);

  final Map<String, CourseVideoTenantConfig> _bySlug;

  /// Tenant slugs registered in this catalog.
  Iterable<String> get tenantSlugs => _bySlug.keys;

  /// Returns the config for [tenantSlug], or `null` when the slug is unknown.
  CourseVideoTenantConfig? configFor(String tenantSlug) {
    final slug = sanitizeCourseVideoTenantSlug(tenantSlug);
    if (slug == null) {
      return null;
    }
    return _bySlug[slug];
  }
}
