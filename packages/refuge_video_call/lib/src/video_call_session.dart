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

  /// True while [leave] is awaiting transport disconnect.
  bool leaving = false;

  /// True after a successful join until [leave] succeeds.
  bool joined = false;

  /// Local microphone mute, starting from the lobby default.
  bool microphoneMuted;

  /// Local camera, starting from the lobby default.
  bool cameraEnabled;

  /// Local captions, starting from the lobby default.
  bool captionsEnabled;

  /// Last join, leave, or refresh failure. Null when the session is healthy.
  VideoCallException? lastError;

  /// Latest token applied to [client].
  VideoCallToken? token;

  int _operationEpoch = 0;
  bool _disposed = false;
  Future<void> _transportChain = Future<void>.value();

  Future<void> _runTransport(Future<void> Function() action) {
    final next = _transportChain.then((_) => action());
    _transportChain = next.catchError((_) {});
    return next;
  }

  /// Joins [request]'s call. Ignored while [joining], [leaving], or [joined].
  ///
  /// Live [VideoCallClient] adapters must keep microphone and camera off on
  /// [VideoCallClient.join] until this session reconciles the lobby privacy
  /// defaults (`microphoneMuted`, `cameraEnabled`, `captionsEnabled`).
  Future<void> join(VideoCallTokenRequest request) async {
    if (joining || leaving || joined) {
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
      await _runTransport(() async {
        if (!_owns(epoch)) {
          return;
        }
        try {
          await client.join(token: minted, userId: request.userId);
          if (!_owns(epoch)) {
            await _abandonTransport();
            return;
          }
          try {
            await _applyMediaReconcilingChanges();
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
          await _abandonTransport();
          if (_owns(epoch)) {
            lastError = error;
            joined = false;
            token = null;
          }
        }
      });
    } on VideoCallException catch (error) {
      if (_owns(epoch)) {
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

  /// Leaves the call and clears the stored token after transport confirms.
  Future<void> leave() async {
    _operationEpoch += 1;
    joining = false;
    leaving = true;
    _notify();
    await _runTransport(() async {
      try {
        await client.leave();
        if (!_disposed) {
          joined = false;
          token = null;
          lastError = null;
        }
      } on VideoCallException catch (error) {
        if (!_disposed) {
          lastError = error;
        }
      } finally {
        if (!_disposed) {
          leaving = false;
          _notify();
        }
      }
    });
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

  /// Invalidates prior in-flight operations, clears [lastError], and joins again.
  Future<void> retry(VideoCallTokenRequest request) async {
    _operationEpoch += 1;
    joining = false;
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
    final epoch = _operationEpoch;
    try {
      await apply();
      if (!_owns(epoch)) {
        return;
      }
      onSuccess();
      lastError = null;
    } on VideoCallException catch (error) {
      if (!_owns(epoch)) {
        return;
      }
      lastError = error;
    }
    _notify();
  }

  Future<void> _applyMediaReconcilingChanges() async {
    var appliedMic = !microphoneMuted;
    var appliedCam = !cameraEnabled;
    var appliedCaptions = !captionsEnabled;
    while (appliedMic != microphoneMuted ||
        appliedCam != cameraEnabled ||
        appliedCaptions != captionsEnabled) {
      final targetMic = microphoneMuted;
      final targetCam = cameraEnabled;
      final targetCaptions = captionsEnabled;
      if (appliedMic != targetMic) {
        await client.setMicrophoneMuted(muted: targetMic);
        appliedMic = targetMic;
      }
      if (appliedCam != targetCam) {
        await client.setCameraEnabled(enabled: targetCam);
        appliedCam = targetCam;
      }
      if (appliedCaptions != targetCaptions) {
        await client.setCaptionsEnabled(enabled: targetCaptions);
        appliedCaptions = targetCaptions;
      }
    }
  }
}
