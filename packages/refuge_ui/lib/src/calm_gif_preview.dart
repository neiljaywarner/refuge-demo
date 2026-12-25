// Keep the Flutter SDK import for compatibility with older Flutter releases.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Builder signature for rendering the active still or animated image URL.
typedef CalmGifImageBuilder =
    Widget Function(BuildContext context, String url, {required bool isPlaying});

/// Sensory-safe GIF preview that renders a still frame by default (`#169`).
///
/// Scrolling feeds never flash unwanted motion or play audio. Members tap to
/// toggle animation unless [MediaQuery.disableAnimationsOf] or platform
/// `AccessibilityFeatures.reduceMotion` (iOS Reduce Motion) is enabled, in
/// which case the preview remains strictly still.
class CalmGifPreview extends StatefulWidget {
  /// Creates a [CalmGifPreview].
  const CalmGifPreview({
    required this.stillUrl,
    required this.animatedUrl,
    super.key,
    this.title = '',
    this.aspectRatio = 16 / 9,
    this.borderRadius = 12,
    this.imageBuilder,
    this.onPlayingChanged,
  });

  /// Static preview URL rendered by default and whenever reduced motion is on.
  final String stillUrl;

  /// Animated rendition URL rendered only after an explicit member tap.
  final String animatedUrl;

  /// Optional accessible description for screen readers.
  final String title;

  /// Aspect ratio of the preview container to prevent feed layout shift.
  final double aspectRatio;

  /// Corner radius of the clipped preview card.
  final double borderRadius;

  /// Optional custom image builder (used in tests or custom caching layers).
  final CalmGifImageBuilder? imageBuilder;

  /// Invoked when the member toggles playback on or off.
  final ValueChanged<bool>? onPlayingChanged;

  @override
  State<CalmGifPreview> createState() => _CalmGifPreviewState();
}

class _CalmGifPreviewState extends State<CalmGifPreview> with WidgetsBindingObserver {
  var _playing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAccessibilityFeatures() {
    final platformReduceMotion =
        WidgetsBinding.instance.platformDispatcher.accessibilityFeatures.reduceMotion;
    final stoppedPlayback = platformReduceMotion && _playing;
    setState(() {
      if (stoppedPlayback) _playing = false;
    });
    if (stoppedPlayback) widget.onPlayingChanged?.call(false);
  }

  @override
  void didUpdateWidget(covariant CalmGifPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.stillUrl != widget.stillUrl || oldWidget.animatedUrl != widget.animatedUrl) {
      _playing = false;
    }
  }

  void _toggle() {
    setState(() => _playing = !_playing);
    widget.onPlayingChanged?.call(_playing);
  }

  bool _isReduceMotion(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context) ||
      WidgetsBinding.instance.platformDispatcher.accessibilityFeatures.reduceMotion;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final reduceMotion = _isReduceMotion(context);
    final isPlaying = !reduceMotion && _playing;
    final activeUrl = isPlaying ? widget.animatedUrl : widget.stillUrl;
    final caption = widget.title.isEmpty ? 'GIF preview' : 'GIF: ${widget.title}';
    final statusText = reduceMotion
        ? 'Still preview, reduced motion enabled'
        : isPlaying
        ? 'Playing, tap to pause'
        : 'Paused, tap to play';

    return Semantics(
      container: true,
      button: !reduceMotion,
      label: '$caption. $statusText.',
      child: ClipRRect(
        borderRadius: .circular(widget.borderRadius),
        child: Material(
          color: colors.surfaceContainerHighest,
          child: InkWell(
            onTap: reduceMotion ? null : _toggle,
            child: AspectRatio(
              aspectRatio: widget.aspectRatio,
              child: Stack(
                fit: .expand,
                children: [
                  widget.imageBuilder?.call(context, activeUrl, isPlaying: isPlaying) ??
                      Image.network(
                        activeUrl,
                        key: ValueKey((widget.stillUrl, widget.animatedUrl)),
                        fit: .cover,
                        gaplessPlayback: true,
                        errorBuilder: (_, _, _) => Center(
                          child: Icon(Icons.broken_image_outlined, color: colors.onSurfaceVariant),
                        ),
                      ),
                  Positioned(
                    right: 10,
                    bottom: 10,
                    child: _CalmGifBadge(reduceMotion: reduceMotion, isPlaying: isPlaying),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CalmGifBadge extends StatelessWidget {
  const _CalmGifBadge({required this.reduceMotion, required this.isPlaying});

  final bool reduceMotion;
  final bool isPlaying;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final label = reduceMotion
        ? 'GIF · Still'
        : isPlaying
        ? 'Pause GIF'
        : 'GIF · Tap to play';
    final icon = reduceMotion
        ? Icons.motion_photos_off_outlined
        : isPlaying
        ? Icons.pause_circle_outline
        : Icons.play_circle_outline;

    return ExcludeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(color: colors.inverseSurface, borderRadius: .circular(999)),
        child: Padding(
          padding: const .symmetric(horizontal: 10, vertical: 6),
          child: Row(
            mainAxisSize: .min,
            children: [
              Icon(icon, size: 16, color: colors.onInverseSurface),
              const SizedBox(width: 6),
              Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(color: colors.onInverseSurface),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
