import 'package:flutter/foundation.dart';
import 'package:refuge_video_call/src/video_call_config.dart';
import 'package:refuge_video_call/src/video_call_token.dart';
import 'package:refuge_video_call/src/video_call_client.dart';

/// Opens a [VideoCallSession] only when group calls are enabled.
class VideoCallFeatureGate {
  /// Creates a gate. [createClient] runs only when [config] is enabled.
  const VideoCallFeatureGate({
    required this.config,
    required this.tokenProvider,
    this.createClient,
  });

  /// Tenant configuration, including the feature flag.
  final VideoCallConfig config;

  /// Mints tokens for join and for refresh recovery.
  final VideoCallTokenProvider tokenProvider;

  /// Builds the transport. Unused when [VideoCallConfig.enabled] is false.
  final VideoCallClient Function()? createClient;

  /// Returns a session, or null when group calls are off.
  VideoCallSession? open() {
    if (!config.enabled) {
      return null;
    }
    final factory = createClient;
    final client = factory == null ? InMemoryVideoCallClient() : factory();
    return VideoCallSession(config: config, tokenProvider: tokenProvider, client: client);
  }
}

/// Join, leave, media toggles, token refresh, and error recovery for one call.
class VideoCallSession extends ChangeNotifier {
  /// Creates a session that already owns [client].
  VideoCallSession({required this.config, required this.tokenProvider, required this.client})
    : microphoneMuted = config.startMuted,
      cameraEnabled = !config.startCameraOff,
      captionsEnabled = config.startCaptionsOn;

  /// Tenant configuration.
  final VideoCallConfig config;

  /// Token mint used on join and when transport refresh fails.
  final VideoCallTokenProvider tokenProvider;

  /// Transport. Constructed only by [VideoCallFeatureGate] when enabled.
  final VideoCallClient client;

  /// True while [join] or [retry] is waiting on the network.
  bool joining = false;

  /// True after a successful join until [leave].
  bool joined = false;

  /// Local microphone mute, starting from the lobby default.
  bool microphoneMuted;

  /// Local camera, starting from the lobby default.
  bool cameraEnabled;

  /// Local captions, starting from the lobby default.
  bool captionsEnabled;

  /// Last join or refresh failure. Null when the session is healthy.
  VideoCallException? lastError;

  /// Latest token applied to [client].
  VideoCallToken? token;

  int _operationEpoch = 0;
  bool _disposed = false;

  /// Joins [request]'s call. A second call while [joining] does nothing.
  Future<void> join(VideoCallTokenRequest request) async {
    if (joining || joined) {
      return;
    }
    final epoch = _operationEpoch;
    joining = true;
    lastError = null;
    _notify();
    try {
      final minted = await tokenProvider(request);
      if (!_owns(epoch)) {
        return;
      }
      await client.join(token: minted, userId: request.userId);
      if (!_owns(epoch)) {
        await _abandonTransport();
        return;
      }
      try {
        await _applyMedia();
      } on VideoCallException catch (error) {
        await _abandonTransport();
        if (_owns(epoch)) {
          lastError = error;
          joined = false;
          token = null;
        }
        return;
      }
      if (!_owns(epoch)) {
        await _abandonTransport();
        return;
      }
      token = minted;
      joined = true;
      lastError = null;
    } on VideoCallException catch (error) {
      if (_owns(epoch)) {
        await _abandonTransport();
        lastError = error;
        joined = false;
        token = null;
      }
    } finally {
      if (_owns(epoch)) {
        joining = false;
        _notify();
      }
    }
  }

  /// Leaves the call and clears the stored token.
  Future<void> leave() async {
    _operationEpoch += 1;
    joining = false;
    joined = false;
    token = null;
    _notify();
    await client.leave();
    _notify();
  }

  /// Mutes or unmutes the microphone and tells [client].
  Future<void> setMicrophoneMuted({required bool muted}) async {
    await _setMedia(
      apply: () => client.setMicrophoneMuted(muted: muted),
      onSuccess: () => microphoneMuted = muted,
    );
  }

  /// Enables or disables the camera and tells [client].
  Future<void> setCameraEnabled({required bool enabled}) async {
    await _setMedia(
      apply: () => client.setCameraEnabled(enabled: enabled),
      onSuccess: () => cameraEnabled = enabled,
    );
  }

  /// Enables or disables captions and tells [client].
  Future<void> setCaptionsEnabled({required bool enabled}) async {
    await _setMedia(
      apply: () => client.setCaptionsEnabled(enabled: enabled),
      onSuccess: () => captionsEnabled = enabled,
    );
  }

  /// Replaces [token]. If [client] refresh throws, mints again through [tokenProvider].
  Future<void> refreshToken(VideoCallTokenRequest request) async {
    final epoch = _operationEpoch;
    try {
      final refreshed = await client.refreshToken(request);
      if (!_owns(epoch)) {
        return;
      }
      await client.applyToken(refreshed);
      if (!_owns(epoch)) {
        return;
      }
      token = refreshed;
      lastError = null;
    } on VideoCallException catch (error) {
      try {
        final minted = await tokenProvider(request);
        if (!_owns(epoch)) {
          return;
        }
        await client.applyToken(minted);
        if (!_owns(epoch)) {
          return;
        }
        token = minted;
        lastError = null;
      } on VideoCallException {
        if (_owns(epoch)) {
          lastError = error;
        }
      }
    }
    _notify();
  }

  /// Clears [lastError] and joins again.
  Future<void> retry(VideoCallTokenRequest request) async {
    lastError = null;
    joined = false;
    _notify();
    await join(request);
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  bool _owns(int epoch) => !_disposed && epoch == _operationEpoch;

  void _notify() {
    if (_disposed) {
      return;
    }
    notifyListeners();
  }

  Future<void> _abandonTransport() async {
    if (client.isJoined) {
      await client.leave();
    }
  }

  Future<void> _setMedia({
    required Future<void> Function() apply,
    required void Function() onSuccess,
  }) async {
    if (!joined) {
      onSuccess();
      _notify();
      return;
    }
    try {
      await apply();
      onSuccess();
      lastError = null;
    } on VideoCallException catch (error) {
      lastError = error;
    }
    _notify();
  }

  Future<void> _applyMedia() async {
    await client.setMicrophoneMuted(muted: microphoneMuted);
    await client.setCameraEnabled(enabled: cameraEnabled);
    await client.setCaptionsEnabled(enabled: captionsEnabled);
  }
}
