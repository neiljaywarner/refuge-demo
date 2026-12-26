// Keep the Flutter SDK import for compatibility with older Flutter releases.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:refuge_course_video/src/course_video_runtime.dart';
import 'package:refuge_course_video/src/course_video_source.dart';
import 'package:refuge_course_video/src/course_video_surface.dart';
import 'package:refuge_course_video/src/course_video_tenant_config.dart';
import 'package:refuge_course_video/src/widgets/course_video_network_surface.dart';

/// Calm-media course video card. Autoplay stays off unless the tenant opts in.
class CourseVideoPlayer extends StatefulWidget {
  /// Creates the player card for [config] and [source].
  const CourseVideoPlayer({
    required this.config,
    required this.source,
    required this.lessonTitle,
    this.surfaceBuilder,
    super.key,
  });

  /// Tenant configuration, including the enabled flag and calm defaults.
  final CourseVideoTenantConfig config;

  /// Lesson playback metadata.
  final CourseVideoSource source;

  /// Lesson title announced with the card.
  final String lessonTitle;

  /// Optional playback surface. Defaults to [CourseVideoNetworkSurface].
  final CourseVideoSurfaceBuilder? surfaceBuilder;

  /// Card semantics identifier for Maestro and widget tests.
  static const cardSemanticsId = 'course_video_card';

  /// Play button semantics identifier.
  static const playSemanticsId = 'course_video_play_button';

  /// Fallback stub semantics identifier.
  static const fallbackSemanticsId = 'course_video_fallback';

  /// In-card playback surface semantics identifier.
  static const playerSemanticsId = 'course_video_player';

  @override
  State<CourseVideoPlayer> createState() => _CourseVideoPlayerState();
}

class _CourseVideoPlayerState extends State<CourseVideoPlayer> {
  CourseVideoRuntime? _runtime;
  var _playing = false;

  @override
  void initState() {
    super.initState();
    _openRuntime();
    _maybeAutoplay();
  }

  @override
  void didUpdateWidget(CourseVideoPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    final configChanged = oldWidget.config != widget.config;
    final sourceChanged =
        oldWidget.source != widget.source || oldWidget.lessonTitle != widget.lessonTitle;
    if (!configChanged && !sourceChanged) {
      return;
    }
    _playing = false;
    if (configChanged) {
      _openRuntime();
    }
    _maybeAutoplay();
  }

  void _openRuntime() {
    _runtime = CourseVideoFeatureGate(config: widget.config).open();
  }

  void _maybeAutoplay() {
    final runtime = _runtime;
    if (runtime == null || !widget.config.calm.autoplay) {
      return;
    }
    if (widget.source.resolve(widget.config).isConfigured) {
      _playing = true;
    }
  }

  Widget _defaultSurface(BuildContext context, CourseVideoSurfaceRequest request) =>
      CourseVideoNetworkSurface(request: request);

  @override
  Widget build(BuildContext context) {
    final copy = widget.config.copy;
    final runtime = _runtime;
    if (runtime == null) {
      return Semantics(
        identifier: CourseVideoPlayer.fallbackSemanticsId,
        label: copy.disabledMessage,
        child: const SizedBox.shrink(),
      );
    }

    final playback = runtime.resolve(widget.source);
    final configured = playback.isConfigured;
    final playing = _playing && configured;
    final duration = playback.durationLabel;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Semantics(
      identifier: CourseVideoPlayer.cardSemanticsId,
      container: true,
      explicitChildNodes: true,
      label: configured
          ? 'Lesson video for ${widget.lessonTitle}'
          : 'Lesson video unavailable for ${widget.lessonTitle}',
      child: Card(
        child: Padding(
          padding: const .all(12),
          child: Column(
            crossAxisAlignment: .stretch,
            children: [
              Text(copy.title, style: theme.textTheme.titleSmall, softWrap: true),
              const SizedBox(height: 8),
              _CourseVideoFrame(
                playback: playback,
                playing: playing,
                muted: widget.config.calm.startMuted,
                showPoster: widget.config.calm.showPoster,
                copy: copy,
                surfaceBuilder: widget.surfaceBuilder ?? _defaultSurface,
              ),
              if (duration != null) ...[
                const SizedBox(height: 8),
                Text('Duration $duration', style: theme.textTheme.bodySmall, softWrap: true),
              ],
              const SizedBox(height: 8),
              if (!configured)
                Semantics(
                  identifier: CourseVideoPlayer.fallbackSemanticsId,
                  liveRegion: true,
                  child: Text(
                    copy.fallbackMessage,
                    style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                    softWrap: true,
                  ),
                )
              else if (playing)
                Semantics(
                  identifier: CourseVideoPlayer.playerSemanticsId,
                  liveRegion: true,
                  child: Text(
                    copy.playingMessage,
                    style: theme.textTheme.bodyMedium,
                    softWrap: true,
                  ),
                )
              else
                Align(
                  alignment: .centerLeft,
                  child: Semantics(
                    identifier: CourseVideoPlayer.playSemanticsId,
                    button: true,
                    label: copy.playSemantics,
                    hint: 'Starts the lesson video',
                    child: FilledButton.icon(
                      onPressed: () => setState(() => _playing = true),
                      icon: const Icon(Icons.play_arrow),
                      label: Text(copy.playLabel),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CourseVideoFrame extends StatelessWidget {
  const _CourseVideoFrame({
    required this.playback,
    required this.playing,
    required this.muted,
    required this.showPoster,
    required this.copy,
    required this.surfaceBuilder,
  });

  final CourseVideoPlayback playback;
  final bool playing;
  final bool muted;
  final bool showPoster;
  final CourseVideoCopy copy;
  final CourseVideoSurfaceBuilder surfaceBuilder;

  @override
  Widget build(BuildContext context) {
    final uri = playback.playbackUri;
    final frame = playing && uri != null
        ? Semantics(
            identifier: CourseVideoPlayer.playerSemanticsId,
            label: copy.playingMessage,
            child: surfaceBuilder(
              context,
              CourseVideoSurfaceRequest(playbackUri: uri, playing: true, muted: muted),
            ),
          )
        : _posterOrStub(context);

    return ClipRRect(
      borderRadius: .circular(8),
      child: AspectRatio(aspectRatio: 16 / 9, child: frame),
    );
  }

  Widget _posterOrStub(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final thumbnail = showPoster ? playback.thumbnailUri : null;
    final neutralStub = _CourseVideoStubArt(
      playing: false,
      configured: playback.isConfigured,
      copy: copy,
    );
    final offlineStub = _CourseVideoStubArt(
      playing: false,
      configured: playback.isConfigured,
      copy: copy,
      offlineFailure: true,
    );
    if (thumbnail == null) {
      return neutralStub;
    }
    return Image.network(
      thumbnail.toString(),
      fit: .cover,
      errorBuilder: (context, error, stackTrace) => offlineStub,
      frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
        if (wasSynchronouslyLoaded || frame != null) {
          return child;
        }
        return ColoredBox(color: scheme.surfaceContainerHighest, child: neutralStub);
      },
    );
  }
}

class _CourseVideoStubArt extends StatelessWidget {
  const _CourseVideoStubArt({
    required this.playing,
    required this.configured,
    required this.copy,
    this.offlineFailure = false,
  });

  final bool playing;
  final bool configured;
  final CourseVideoCopy copy;
  final bool offlineFailure;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final icon = playing
        ? Icons.ondemand_video
        : configured
        ? Icons.play_circle_outline
        : Icons.videocam_off_outlined;
    final label = configured
        ? (playing
              ? copy.playingMessage
              : offlineFailure
              ? copy.offlinePreviewMessage
              : copy.previewPlaceholderMessage)
        : copy.fallbackMessage;

    return Semantics(
      container: true,
      label: label,
      child: ColoredBox(
        color: scheme.primaryContainer,
        child: Center(child: Icon(icon, size: 40, color: scheme.onPrimaryContainer)),
      ),
    );
  }
}
