import 'package:flutter/foundation.dart';
import 'package:refuge_stream/src/refuge_stream_config.dart';
import 'package:refuge_stream/src/refuge_stream_token.dart';
import 'package:refuge_stream/src/stream_call_client.dart';

/// Opens a [RefugeStreamSession] only when group calls are enabled.
class RefugeStreamFeatureGate {
  /// Creates a gate. [createClient] runs only when [config] is enabled.
  const RefugeStreamFeatureGate({
    required this.config,
    required this.tokenProvider,
    this.createClient,
  });

  /// Tenant configuration, including the feature flag.
  final RefugeStreamConfig config;

  /// Mints tokens for join and for refresh recovery.
  final StreamTokenProvider tokenProvider;

  /// Builds the transport. Unused when [RefugeStreamConfig.enabled] is false.
  final StreamCallClient Function()? createClient;

  /// Returns a session, or null when group calls are off.
  RefugeStreamSession? open() {
    if (!config.enabled) {
      return null;
    }
    final factory = createClient;
    final client = factory == null ? InMemoryStreamCallClient() : factory();
    return RefugeStreamSession(config: config, tokenProvider: tokenProvider, client: client);
  }
}

/// Join, leave, media toggles, token refresh, and error recovery for one call.
class RefugeStreamSession extends ChangeNotifier {
  /// Creates a session that already owns [client].
  RefugeStreamSession({required this.config, required this.tokenProvider, required this.client})
    : microphoneMuted = config.startMuted,
      cameraEnabled = !config.startCameraOff,
      captionsEnabled = config.startCaptionsOn;

  /// Tenant configuration.
  final RefugeStreamConfig config;

  /// Token mint used on join and when transport refresh fails.
  final StreamTokenProvider tokenProvider;

  /// Transport. Constructed only by [RefugeStreamFeatureGate] when enabled.
  final StreamCallClient client;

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
  RefugeStreamException? lastError;

  /// Latest token applied to [client].
  RefugeStreamToken? token;

  /// Joins [request]'s call. A second call while [joining] does nothing.
  Future<void> join(RefugeStreamTokenRequest request) async {
    if (joining || joined) {
      return;
    }
    joining = true;
    lastError = null;
    notifyListeners();
    try {
      final minted = await tokenProvider(request);
      await client.join(token: minted, userId: request.userId);
      token = minted;
      joined = true;
      await _applyMedia();
    } on RefugeStreamException catch (error) {
      lastError = error;
      joined = false;
    } finally {
      joining = false;
      notifyListeners();
    }
  }

  /// Leaves the call and clears the stored token.
  Future<void> leave() async {
    await client.leave();
    joined = false;
    token = null;
    notifyListeners();
  }

  /// Mutes or unmutes the microphone and tells [client].
  Future<void> setMicrophoneMuted({required bool muted}) async {
    microphoneMuted = muted;
    if (joined) {
      await client.setMicrophoneMuted(muted: muted);
    }
    notifyListeners();
  }

  /// Enables or disables the camera and tells [client].
  Future<void> setCameraEnabled({required bool enabled}) async {
    cameraEnabled = enabled;
    if (joined) {
      await client.setCameraEnabled(enabled: enabled);
    }
    notifyListeners();
  }

  /// Enables or disables captions and tells [client].
  Future<void> setCaptionsEnabled({required bool enabled}) async {
    captionsEnabled = enabled;
    if (joined) {
      await client.setCaptionsEnabled(enabled: enabled);
    }
    notifyListeners();
  }

  /// Replaces [token]. If [client] refresh throws, mints again through [tokenProvider].
  Future<void> refreshToken(RefugeStreamTokenRequest request) async {
    try {
      token = await client.refreshToken(request);
      lastError = null;
    } on RefugeStreamException catch (error) {
      try {
        token = await tokenProvider(request);
        lastError = null;
      } on RefugeStreamException {
        lastError = error;
      }
    }
    notifyListeners();
  }

  /// Clears [lastError] and joins again.
  Future<void> retry(RefugeStreamTokenRequest request) async {
    lastError = null;
    joined = false;
    notifyListeners();
    await join(request);
  }

  Future<void> _applyMedia() async {
    await client.setMicrophoneMuted(muted: microphoneMuted);
    await client.setCameraEnabled(enabled: cameraEnabled);
    await client.setCaptionsEnabled(enabled: captionsEnabled);
  }
}
