import 'package:flutter/foundation.dart';
import 'package:refuge_course_video/src/course_video_tenant_config.dart';
import 'package:refuge_course_video/src/course_video_urls.dart';
import 'package:refuge_course_video/src/hosted_playback_adapter.dart';

/// One lesson's optional video metadata, using capability field names.
@immutable
class CourseVideoSource {
  /// Creates a playback source from optional lesson metadata.
  const CourseVideoSource({this.playbackId, this.videoUrl, this.durationSeconds});

  /// Unkeyed stub used when no playback source is configured.
  static const unconfigured = CourseVideoSource();

  /// Public playback id. Never a signing key or secret.
  final String? playbackId;

  /// Optional HTTPS fallback URL when no playback id is present.
  final String? videoUrl;

  /// Optional runtime in seconds.
  final int? durationSeconds;

  /// Sanitized playback id, or `null` when missing or invalid.
  String? get sanitizedPlaybackId => sanitizeCourseVideoPlaybackId(playbackId);

  /// Resolves playback for [config]. Disabled tenants get the offline stub.
  CourseVideoPlayback resolve(CourseVideoTenantConfig config) {
    if (!config.enabled) {
      return CourseVideoPlayback.offline;
    }
    final id = sanitizedPlaybackId;
    if (id != null) {
      return CourseVideoPlayback(
        playbackUri: HostedPlaybackAdapter.playbackUri(
          playbackId: id,
          playbackHost: config.playbackHost,
        ),
        thumbnailUri: HostedPlaybackAdapter.thumbnailUri(
          playbackId: id,
          thumbnailHost: config.thumbnailHost,
        ),
        durationSeconds: durationSeconds,
      );
    }
    final fallback = sanitizeCourseVideoUrl(videoUrl);
    if (fallback != null) {
      return CourseVideoPlayback(playbackUri: fallback, durationSeconds: durationSeconds);
    }
    return CourseVideoPlayback.offline;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CourseVideoSource &&
          playbackId == other.playbackId &&
          videoUrl == other.videoUrl &&
          durationSeconds == other.durationSeconds;

  @override
  int get hashCode => Object.hash(playbackId, videoUrl, durationSeconds);
}

/// Resolved playback URLs for one tenant and source.
@immutable
class CourseVideoPlayback {
  /// Creates a resolved playback snapshot.
  const CourseVideoPlayback({this.playbackUri, this.thumbnailUri, this.durationSeconds});

  /// Offline stub with no network URLs.
  static const offline = CourseVideoPlayback();

  /// HTTPS playback URI, or `null` for the offline stub.
  final Uri? playbackUri;

  /// HTTPS thumbnail URI, or `null` when no poster can be built.
  final Uri? thumbnailUri;

  /// Optional runtime in seconds.
  final int? durationSeconds;

  /// True when a playable HTTPS source resolved.
  bool get isConfigured => playbackUri != null;

  /// Human duration label, or `null` when runtime is missing or invalid.
  String? get durationLabel => formatCourseVideoDuration(durationSeconds);
}
