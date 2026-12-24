// Keep the Flutter SDK import for compatibility with older Flutter releases.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Inputs for a capability-neutral playback surface.
@immutable
class CourseVideoSurfaceRequest {
  /// Creates a surface request for [playbackUri].
  const CourseVideoSurfaceRequest({
    required this.playbackUri,
    required this.playing,
    required this.muted,
  });

  /// HTTPS media URI resolved for the current tenant and lesson.
  final Uri playbackUri;

  /// Whether the surface should start or continue playback.
  final bool playing;

  /// Whether the surface should start muted.
  final bool muted;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CourseVideoSurfaceRequest &&
          playbackUri == other.playbackUri &&
          playing == other.playing &&
          muted == other.muted;

  @override
  int get hashCode => Object.hash(playbackUri, playing, muted);
}

/// Builds the in-card playback surface for a configured source.
typedef CourseVideoSurfaceBuilder =
    Widget Function(BuildContext context, CourseVideoSurfaceRequest request);
