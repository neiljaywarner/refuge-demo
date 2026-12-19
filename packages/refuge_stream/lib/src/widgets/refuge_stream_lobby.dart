import 'dart:async';

// Keep the Flutter SDK import for compatibility with older Flutter releases.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:refuge_stream/src/refuge_stream_session.dart';
import 'package:refuge_stream/src/refuge_stream_token.dart';

/// Calm pre-join lobby. Defaults come from [RefugeStreamSession.config].
class RefugeStreamLobby extends StatelessWidget {
  /// Creates a lobby bound to [session] and [request].
  const RefugeStreamLobby({required this.session, required this.request, super.key});

  /// Session that owns mute, camera, captions, and join.
  final RefugeStreamSession session;

  /// Join request passed to [RefugeStreamSession.join].
  final RefugeStreamTokenRequest request;

  @override
  Widget build(BuildContext context) {
    final theme = session.config.theme;
    final copy = session.config.copy;
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) => Material(
        color: theme.background,
        child: Column(
          crossAxisAlignment: .start,
          children: [
            Text(copy.lobbyTitle, style: TextStyle(color: theme.foreground, fontSize: 22)),
            const SizedBox(height: 12),
            _Toggle(
              label: session.microphoneMuted ? copy.unmuteMicLabel : copy.muteMicLabel,
              value: session.microphoneMuted,
              foreground: theme.foreground,
              onChanged: (muted) => unawaited(session.setMicrophoneMuted(muted: muted)),
            ),
            _Toggle(
              label: session.cameraEnabled ? copy.cameraOffLabel : copy.cameraOnLabel,
              value: session.cameraEnabled,
              foreground: theme.foreground,
              onChanged: (enabled) => unawaited(session.setCameraEnabled(enabled: enabled)),
            ),
            _Toggle(
              label: session.captionsEnabled ? copy.captionsOffLabel : copy.captionsOnLabel,
              value: session.captionsEnabled,
              foreground: theme.foreground,
              onChanged: (enabled) => unawaited(session.setCaptionsEnabled(enabled: enabled)),
            ),
            const SizedBox(height: 16),
            Semantics(
              button: true,
              label: session.joining ? copy.joiningLabel : copy.joinLabel,
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: theme.accent),
                onPressed: session.joining ? null : () => unawaited(session.join(request)),
                child: session.joining
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          semanticsLabel: copy.joiningLabel,
                        ),
                      )
                    : Text(copy.joinLabel),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Toggle extends StatelessWidget {
  const _Toggle({
    required this.label,
    required this.value,
    required this.foreground,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final Color foreground;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    toggled: value,
    child: SwitchListTile(
      contentPadding: .zero,
      title: Text(label, style: TextStyle(color: foreground)),
      value: value,
      onChanged: onChanged,
    ),
  );
}
