import 'dart:async';

// Keep the Flutter SDK import for compatibility with older Flutter releases.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:refuge_stream/src/refuge_stream_session.dart';
import 'package:refuge_stream/src/refuge_stream_token.dart';

/// Active-call controls: mute, camera, captions, leave, and an error banner.
class RefugeStreamControls extends StatelessWidget {
  /// Creates the control bar for [session].
  const RefugeStreamControls({required this.session, required this.request, super.key});

  /// Session the buttons mutate.
  final RefugeStreamSession session;

  /// Request used when the visitor retries a failed join.
  final RefugeStreamTokenRequest request;

  @override
  Widget build(BuildContext context) {
    final theme = session.config.theme;
    final copy = session.config.copy;
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) => ColoredBox(
        color: theme.surface,
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            if (session.lastError != null)
              ColoredBox(
                color: theme.error,
                child: Padding(
                  padding: const .all(12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(copy.errorBanner, style: TextStyle(color: theme.foreground)),
                      ),
                      Semantics(
                        button: true,
                        label: copy.retryLabel,
                        child: TextButton(
                          onPressed: () => unawaited(session.retry(request)),
                          child: Text(copy.retryLabel, style: TextStyle(color: theme.foreground)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            Wrap(
              children: [
                _Control(
                  label: session.microphoneMuted ? copy.unmuteMicLabel : copy.muteMicLabel,
                  foreground: theme.foreground,
                  onPressed: () =>
                      unawaited(session.setMicrophoneMuted(muted: !session.microphoneMuted)),
                ),
                _Control(
                  label: session.cameraEnabled ? copy.cameraOffLabel : copy.cameraOnLabel,
                  foreground: theme.foreground,
                  onPressed: () =>
                      unawaited(session.setCameraEnabled(enabled: !session.cameraEnabled)),
                ),
                _Control(
                  label: session.captionsEnabled ? copy.captionsOffLabel : copy.captionsOnLabel,
                  foreground: theme.foreground,
                  onPressed: () =>
                      unawaited(session.setCaptionsEnabled(enabled: !session.captionsEnabled)),
                ),
                _Control(
                  label: copy.leaveLabel,
                  foreground: theme.foreground,
                  onPressed: () => unawaited(session.leave()),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Control extends StatelessWidget {
  const _Control({required this.label, required this.foreground, required this.onPressed});

  final String label;
  final Color foreground;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: TextButton(
      onPressed: onPressed,
      child: Text(label, style: TextStyle(color: foreground)),
    ),
  );
}
