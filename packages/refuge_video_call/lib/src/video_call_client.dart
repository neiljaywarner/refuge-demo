import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:refuge_video_call/src/video_call_token.dart';

/// Someone currently in a call.
@immutable
class VideoCallParticipant {
  /// Creates a participant snapshot.
  const VideoCallParticipant({
    required this.id,
    required this.displayName,
    this.microphoneMuted = true,
    this.cameraEnabled = false,
  });

  /// Stable participant id.
  final String id;

  /// Name shown in the call.
  final String displayName;

  /// Whether this participant's microphone is muted.
  final bool microphoneMuted;

  /// Whether this participant's camera is on.
  final bool cameraEnabled;

  /// Returns a copy with the given fields replaced.
  VideoCallParticipant copyWith({bool? microphoneMuted, bool? cameraEnabled}) =>
      VideoCallParticipant(
        id: id,
        displayName: displayName,
        microphoneMuted: microphoneMuted ?? this.microphoneMuted,
        cameraEnabled: cameraEnabled ?? this.cameraEnabled,
      );
}

/// Call transport. Tests use [InMemoryVideoCallClient] or a fake.
abstract interface class VideoCallClient {
  /// Joins [token]'s call as [userId].
  Future<void> join({required VideoCallToken token, required String userId});

  /// Leaves the current call.
  Future<void> leave();

  /// Installs a replacement [token] on an already joined call.
  Future<void> applyToken(VideoCallToken token);

  /// Mutes or unmutes the local microphone.
  Future<void> setMicrophoneMuted({required bool muted});

  /// Enables or disables the local camera.
  Future<void> setCameraEnabled({required bool enabled});

  /// Enables or disables captions for the local participant.
  Future<void> setCaptionsEnabled({required bool enabled});

  /// Asks the transport for a replacement token.
  Future<VideoCallToken> refreshToken(VideoCallTokenRequest request);

  /// People currently in the call.
  List<VideoCallParticipant> get participants;

  /// Whether [join] has succeeded and [leave] has not.
  bool get isJoined;

  /// Emits whenever [participants] changes.
  Stream<List<VideoCallParticipant>> get participantEvents;
}

/// Call client that keeps state in memory and never contacts a network.
class InMemoryVideoCallClient implements VideoCallClient {
  /// Creates an in-memory client.
  ///
  /// [refresh] supplies the next token. When it is omitted, refresh extends the
  /// current token's expiry by one hour and keeps the same value.
  InMemoryVideoCallClient({this.refresh, this.failNextJoin = false, this.failNextMedia = false});

  /// Optional refresh implementation.
  final Future<VideoCallToken> Function(VideoCallTokenRequest request)? refresh;

  /// When true, the next [join] throws and the flag clears.
  bool failNextJoin;

  /// When true, the next media setter throws and the flag clears.
  bool failNextMedia;

  final StreamController<List<VideoCallParticipant>> _participants =
      StreamController<List<VideoCallParticipant>>.broadcast();

  List<VideoCallParticipant> _people = const [];
  bool _joined = false;
  bool _captions = false;
  VideoCallToken? _token;

  @override
  List<VideoCallParticipant> get participants => List.unmodifiable(_people);

  @override
  bool get isJoined => _joined;

  /// Whether captions are enabled for the local participant.
  bool get captionsEnabled => _captions;

  @override
  Stream<List<VideoCallParticipant>> get participantEvents => _participants.stream;

  @override
  Future<void> join({required VideoCallToken token, required String userId}) async {
    if (failNextJoin) {
      failNextJoin = false;
      throw const VideoCallException('join failed');
    }
    _token = token;
    _joined = true;
    _people = [VideoCallParticipant(id: userId, displayName: userId)];
    _emit();
  }

  @override
  Future<void> leave() async {
    _joined = false;
    _people = const [];
    _token = null;
    _emit();
  }

  @override
  Future<void> applyToken(VideoCallToken token) async {
    if (!_joined) {
      throw const VideoCallException('apply token failed');
    }
    _token = token;
  }

  @override
  Future<void> setMicrophoneMuted({required bool muted}) async =>
      _runMedia(onChange: () => _updateLocal((person) => person.copyWith(microphoneMuted: muted)));

  @override
  Future<void> setCameraEnabled({required bool enabled}) async =>
      _runMedia(onChange: () => _updateLocal((person) => person.copyWith(cameraEnabled: enabled)));

  @override
  Future<void> setCaptionsEnabled({required bool enabled}) async =>
      _runMedia(onChange: () => _captions = enabled);

  @override
  Future<VideoCallToken> refreshToken(VideoCallTokenRequest request) async {
    final custom = refresh;
    if (custom != null) {
      return custom(request);
    }
    final current = _token;
    if (current == null) {
      throw const VideoCallException('refresh failed');
    }
    return VideoCallToken(
      value: current.value,
      expiresAt: current.expiresAt.add(const Duration(hours: 1)),
    );
  }

  Future<void> _runMedia({required void Function() onChange}) async {
    _guardMedia();
    onChange();
  }

  void _guardMedia() {
    if (failNextMedia) {
      failNextMedia = false;
      throw const VideoCallException('media failed');
    }
  }

  void _updateLocal(VideoCallParticipant Function(VideoCallParticipant person) update) {
    if (_people.isEmpty) {
      return;
    }
    _people = [update(_people.first), ..._people.skip(1)];
    _emit();
  }

  void _emit() {
    if (!_participants.isClosed) {
      _participants.add(List.unmodifiable(_people));
    }
  }
}
