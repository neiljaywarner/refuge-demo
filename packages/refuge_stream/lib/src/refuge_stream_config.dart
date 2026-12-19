// Keep the Flutter SDK import for compatibility with older Flutter releases.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Colors a tenant supplies for call chrome. This package stores none of its own.
@immutable
class RefugeStreamThemeData {
  /// Creates a palette from tenant tokens.
  const RefugeStreamThemeData({
    required this.background,
    required this.surface,
    required this.foreground,
    required this.accent,
    required this.error,
  });

  /// Page background.
  final Color background;

  /// Control and card surface.
  final Color surface;

  /// Primary text and icon color.
  final Color foreground;

  /// Primary action color.
  final Color accent;

  /// Error banner color.
  final Color error;

  /// Returns a palette interpolated toward [other].
  RefugeStreamThemeData lerp(RefugeStreamThemeData other, double t) => RefugeStreamThemeData(
    background: Color.lerp(background, other.background, t)!,
    surface: Color.lerp(surface, other.surface, t)!,
    foreground: Color.lerp(foreground, other.foreground, t)!,
    accent: Color.lerp(accent, other.accent, t)!,
    error: Color.lerp(error, other.error, t)!,
  );
}

/// Theme extension so a tenant can hang [RefugeStreamThemeData] on `ThemeData`.
class RefugeStreamTheme extends ThemeExtension<RefugeStreamTheme> {
  /// Creates an extension that carries [data].
  const RefugeStreamTheme({required this.data});

  /// Tenant palette.
  final RefugeStreamThemeData data;

  @override
  RefugeStreamTheme copyWith({RefugeStreamThemeData? data}) =>
      RefugeStreamTheme(data: data ?? this.data);

  @override
  RefugeStreamTheme lerp(ThemeExtension<RefugeStreamTheme>? other, double t) {
    if (other is! RefugeStreamTheme) {
      return this;
    }
    return RefugeStreamTheme(data: data.lerp(other.data, t));
  }
}

/// Labels a tenant supplies. Defaults stay generic.
@immutable
class RefugeStreamCopy {
  /// Creates call chrome labels.
  const RefugeStreamCopy({
    this.lobbyTitle = 'Join call',
    this.joinLabel = 'Join',
    this.joiningLabel = 'Joining',
    this.leaveLabel = 'Leave call',
    this.muteMicLabel = 'Mute microphone',
    this.unmuteMicLabel = 'Unmute microphone',
    this.cameraOffLabel = 'Turn camera off',
    this.cameraOnLabel = 'Turn camera on',
    this.captionsOnLabel = 'Turn captions on',
    this.captionsOffLabel = 'Turn captions off',
    this.retryLabel = 'Try again',
    this.errorBanner = 'The call could not connect.',
  });

  /// Lobby heading.
  final String lobbyTitle;

  /// Idle join button.
  final String joinLabel;

  /// Join button while the session is connecting.
  final String joiningLabel;

  /// Leave control.
  final String leaveLabel;

  /// Control that mutes the microphone.
  final String muteMicLabel;

  /// Control that unmutes the microphone.
  final String unmuteMicLabel;

  /// Control that disables the camera.
  final String cameraOffLabel;

  /// Control that enables the camera.
  final String cameraOnLabel;

  /// Control that enables captions.
  final String captionsOnLabel;

  /// Control that disables captions.
  final String captionsOffLabel;

  /// Retry control on the error banner.
  final String retryLabel;

  /// Short error shown when join or refresh fails.
  final String errorBanner;
}

/// Everything a tenant passes in before a call screen is built.
@immutable
class RefugeStreamConfig {
  /// Creates a call configuration.
  const RefugeStreamConfig({
    required this.enabled,
    required this.theme,
    this.copy = const RefugeStreamCopy(),
    this.startMuted = true,
    this.startCameraOff = true,
    this.startCaptionsOn = false,
  });

  /// When false, [RefugeStreamFeatureGate] builds nothing.
  final bool enabled;

  /// Tenant palette.
  final RefugeStreamThemeData theme;

  /// Tenant labels.
  final RefugeStreamCopy copy;

  /// Lobby starts with the microphone muted.
  final bool startMuted;

  /// Lobby starts with the camera off.
  final bool startCameraOff;

  /// Lobby starts with captions enabled.
  final bool startCaptionsOn;
}
