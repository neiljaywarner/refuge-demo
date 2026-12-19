import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:refuge_stream/src/refuge_stream_token.dart';

/// Someone currently in a call.
@immutable
class RefugeStreamParticipant {
  /// Creates a participant snapshot.
  const RefugeStreamParticipant({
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
  RefugeStreamParticipant copyWith({bool? microphoneMuted, bool? cameraEnabled}) =>
      RefugeStreamParticipant(
        id: id,
        displayName: displayName,
        microphoneMuted: microphoneMuted ?? this.microphoneMuted,
        cameraEnabled: cameraEnabled ?? this.cameraEnabled,
      );
}

/// Call transport. Tests use [InMemoryStreamCallClient] or a fake.
abstract interface class StreamCallClient {
  /// Joins [token]'s call as [userId].
  Future<void> join({required RefugeStreamToken token, required String userId});

  /// Leaves the current call.
  Future<void> leave();

  /// Mutes or unmutes the local microphone.
  Future<void> setMicrophoneMuted({required bool muted});

  /// Enables or disables the local camera.
  Future<void> setCameraEnabled({required bool enabled});

  /// Enables or disables captions for the local participant.
  Future<void> setCaptionsEnabled({required bool enabled});

  /// Asks the transport for a replacement token.
  Future<RefugeStreamToken> refreshToken(RefugeStreamTokenRequest request);

  /// People currently in the call.
  List<RefugeStreamParticipant> get participants;

  /// Whether [join] has succeeded and [leave] has not.
  bool get isJoined;

  /// Emits whenever [participants] changes.
  Stream<List<RefugeStreamParticipant>> get participantEvents;
}

/// Call client that keeps state in memory and never contacts a network.
class InMemoryStreamCallClient implements StreamCallClient {
  /// Creates an in-memory client.
  ///
  /// [refresh] supplies the next token. When it is omitted, refresh extends the
  /// current token's expiry by one hour and keeps the same value.
  InMemoryStreamCallClient({this.refresh, this.failNextJoin = false});

  /// Optional refresh implementation.
  final Future<RefugeStreamToken> Function(RefugeStreamTokenRequest request)? refresh;

  /// When true, the next [join] throws and the flag clears.
  bool failNextJoin;

  final StreamController<List<RefugeStreamParticipant>> _participants =
      StreamController<List<RefugeStreamParticipant>>.broadcast();

  List<RefugeStreamParticipant> _people = const [];
  bool _joined = false;
  bool _captions = false;
  RefugeStreamToken? _token;

  @override
  List<RefugeStreamParticipant> get participants => _people;

  @override
  bool get isJoined => _joined;

  /// Whether captions are enabled for the local participant.
  bool get captionsEnabled => _captions;

  @override
  Stream<List<RefugeStreamParticipant>> get participantEvents => _participants.stream;

  @override
  Future<void> join({required RefugeStreamToken token, required String userId}) async {
    if (failNextJoin) {
      failNextJoin = false;
      throw const RefugeStreamException('join failed');
    }
    _token = token;
    _joined = true;
    _people = [RefugeStreamParticipant(id: userId, displayName: userId)];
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
  Future<void> setMicrophoneMuted({required bool muted}) async {
    _updateLocal((person) => person.copyWith(microphoneMuted: muted));
  }

  @override
  Future<void> setCameraEnabled({required bool enabled}) async {
    _updateLocal((person) => person.copyWith(cameraEnabled: enabled));
  }

  @override
  Future<void> setCaptionsEnabled({required bool enabled}) async {
    _captions = enabled;
  }

  @override
  Future<RefugeStreamToken> refreshToken(RefugeStreamTokenRequest request) async {
    final custom = refresh;
    if (custom != null) {
      return custom(request);
    }
    final current = _token;
    if (current == null) {
      throw const RefugeStreamException('refresh failed');
    }
    final next = RefugeStreamToken(
      value: current.value,
      expiresAt: current.expiresAt.add(const Duration(hours: 1)),
    );
    _token = next;
    return next;
  }

  void _updateLocal(RefugeStreamParticipant Function(RefugeStreamParticipant person) update) {
    if (_people.isEmpty) {
      return;
    }
    _people = [update(_people.first), ..._people.skip(1)];
    _emit();
  }

  void _emit() {
    if (!_participants.isClosed) {
      _participants.add(_people);
    }
  }
}
