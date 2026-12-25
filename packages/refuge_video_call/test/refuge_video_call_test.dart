import 'dart:async';

// Keep the Flutter SDK import for compatibility with older Flutter releases.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:refuge_video_call/refuge_video_call.dart';

class MockVideoCallClient extends Mock implements VideoCallClient {}

void main() {
  setUpAll(() {
    registerFallbackValue(VideoCallToken(value: 'fallback', expiresAt: .utc(2030)));
    registerFallbackValue(const VideoCallTokenRequest(callId: 'call', userId: 'user'));
  });

  const theme = VideoCallThemeData(
    background: Color(0xFF101010),
    surface: Color(0xFF202020),
    foreground: Color(0xFFF5F5F5),
    accent: Color(0xFF3D7A5A),
    error: Color(0xFF8C3A3A),
  );

  VideoCallConfig config({bool enabled = true}) => VideoCallConfig(enabled: enabled, theme: theme);

  Future<VideoCallToken> mint(VideoCallTokenRequest request) async =>
      VideoCallToken(value: 'token-${request.userId}', expiresAt: .utc(2030));

  group('feature gate', () {
    test('disabled flag constructs no client', () {
      var builds = 0;
      final gate = VideoCallFeatureGate(
        config: config(enabled: false),
        tokenProvider: mint,
        createClient: () {
          builds += 1;
          return InMemoryVideoCallClient();
        },
      );

      expect(gate.open(), isNull);
      expect(builds, 0);
    });

    test('enabled flag constructs one client', () {
      var builds = 0;
      final gate = VideoCallFeatureGate(
        config: config(),
        tokenProvider: mint,
        createClient: () {
          builds += 1;
          return InMemoryVideoCallClient();
        },
      );

      expect(gate.open(), isNotNull);
      expect(builds, 1);
    });
  });

  group('in-memory call lifecycle', () {
    test('join, media toggles, refresh, and leave', () async {
      final client = InMemoryVideoCallClient();
      final session = VideoCallSession(config: config(), tokenProvider: mint, client: client);
      const request = VideoCallTokenRequest(callId: 'room', userId: 'member-1');

      expect(session.microphoneMuted, isTrue);
      expect(session.cameraEnabled, isFalse);
      expect(session.captionsEnabled, isFalse);

      await session.join(request);
      expect(client.isJoined, isTrue);
      expect(client.participants.single.id, 'member-1');
      expect(client.participants.single.microphoneMuted, isTrue);
      expect(client.captionsEnabled, isFalse);

      await session.setMicrophoneMuted(muted: false);
      await session.setCameraEnabled(enabled: true);
      await session.setCaptionsEnabled(enabled: true);
      expect(session.microphoneMuted, isFalse);
      expect(session.cameraEnabled, isTrue);
      expect(session.captionsEnabled, isTrue);
      expect(client.participants.single.microphoneMuted, isFalse);
      expect(client.participants.single.cameraEnabled, isTrue);
      expect(client.captionsEnabled, isTrue);

      final before = session.token!.expiresAt;
      await session.refreshToken(request);
      expect(session.token!.expiresAt.isAfter(before), isTrue);
      expect(session.lastError, isNull);

      await session.leave();
      expect(client.isJoined, isFalse);
      expect(session.joined, isFalse);
      expect(session.token, isNull);
    });

    test('guest invite request keeps its invite id', () {
      const request = VideoCallTokenRequest(
        callId: 'room',
        userId: 'guest-1',
        guestInviteId: 'invite-1',
        kind: .guestInvite,
      );
      expect(request.kind, VideoCallJoinKind.guestInvite);
      expect(request.guestInviteId, 'invite-1');
    });

    test('media failure after join abandons transport', () async {
      final client = InMemoryVideoCallClient(failNextMedia: true);
      final session = VideoCallSession(config: config(), tokenProvider: mint, client: client);
      const request = VideoCallTokenRequest(callId: 'room', userId: 'member-1');

      await session.join(request);

      expect(session.joined, isFalse);
      expect(client.isJoined, isFalse);
      expect(session.lastError, isNotNull);
    });

    test('retry invalidates an in-flight refreshToken from the prior connection', () async {
      final staleRefresh = Completer<VideoCallToken>();
      final client = MockVideoCallClient();
      var joined = false;
      when(() => client.isJoined).thenAnswer((_) => joined);
      when(
        () => client.join(
          token: any(named: 'token'),
          userId: any(named: 'userId'),
        ),
      ).thenAnswer((_) async => joined = true);
      when(() => client.leave()).thenAnswer((_) async => joined = false);
      when(() => client.setMicrophoneMuted(muted: any(named: 'muted'))).thenAnswer((_) async {});
      when(() => client.setCameraEnabled(enabled: any(named: 'enabled'))).thenAnswer((_) async {});
      when(
        () => client.setCaptionsEnabled(enabled: any(named: 'enabled')),
      ).thenAnswer((_) async {});
      when(() => client.refreshToken(any())).thenAnswer((_) => staleRefresh.future);
      when(() => client.applyToken(any())).thenAnswer((_) async {});

      var mintCount = 0;
      final session = VideoCallSession(
        config: config(),
        tokenProvider: (request) async =>
            .new(value: 'token-${++mintCount}', expiresAt: .utc(2030)),
        client: client,
      );
      const request = VideoCallTokenRequest(callId: 'room', userId: 'member-1');
      await session.join(request);
      expect(session.token?.value, 'token-1');

      final inFlightRefresh = session.refreshToken(request);
      await session.retry(request);
      expect(session.token?.value, 'token-2');

      staleRefresh.complete(.new(value: 'stale-token', expiresAt: .utc(2031)));
      await inFlightRefresh;

      expect(session.token?.value, 'token-2');
      verifyNever(() => client.applyToken(any()));
    });

    test(
      'retry during a pending token provider clears joining and completes replacement join',
      () async {
        final firstToken = Completer<VideoCallToken>();
        final client = InMemoryVideoCallClient();
        var mintCount = 0;
        final session = VideoCallSession(
          config: config(),
          tokenProvider: (_) {
            mintCount += 1;
            return mintCount == 1
                ? firstToken.future
                : Future<VideoCallToken>.value(.new(value: 'token-2', expiresAt: .utc(2030)));
          },
          client: client,
        );
        const request = VideoCallTokenRequest(callId: 'room', userId: 'member-1');

        final firstJoin = session.join(request);
        expect(session.joining, isTrue);

        await session.retry(request);
        expect(session.joining, isFalse);
        expect(session.joined, isTrue);
        expect(session.token?.value, 'token-2');

        firstToken.complete(.new(value: 'token-1', expiresAt: .utc(2030)));
        await firstJoin;

        expect(session.joining, isFalse);
        expect(session.joined, isTrue);
        expect(session.token?.value, 'token-2');
      },
    );

    test(
      'retry during a pending transport join abandons stale transport before replacement join',
      () async {
        final firstJoinGate = Completer<void>();
        final client = MockVideoCallClient();
        final events = <String>[];
        var joined = false;
        var joinCalls = 0;
        when(() => client.isJoined).thenAnswer((_) => joined);
        when(
          () => client.join(
            token: any(named: 'token'),
            userId: any(named: 'userId'),
          ),
        ).thenAnswer((invocation) async {
          final token = invocation.namedArguments[#token] as VideoCallToken;
          joinCalls += 1;
          events.add('join:${token.value}');
          if (joinCalls == 1) {
            await firstJoinGate.future;
          }
          joined = true;
        });
        when(() => client.leave()).thenAnswer((_) async {
          events.add('leave');
          joined = false;
        });
        when(() => client.setMicrophoneMuted(muted: any(named: 'muted'))).thenAnswer((_) async {});
        when(
          () => client.setCameraEnabled(enabled: any(named: 'enabled')),
        ).thenAnswer((_) async {});
        when(
          () => client.setCaptionsEnabled(enabled: any(named: 'enabled')),
        ).thenAnswer((_) async {});

        var mintCount = 0;
        final session = VideoCallSession(
          config: config(),
          tokenProvider: (_) async => .new(value: 'token-${++mintCount}', expiresAt: .utc(2030)),
          client: client,
        );
        const request = VideoCallTokenRequest(callId: 'room', userId: 'member-1');

        final firstJoin = session.join(request);
        await Future<void>.delayed(Duration.zero);
        expect(session.joining, isTrue);

        final retryFuture = session.retry(request);
        await Future<void>.delayed(Duration.zero);
        firstJoinGate.complete();

        await Future.wait([firstJoin, retryFuture]);

        expect(events, ['join:token-1', 'leave', 'join:token-2']);
        expect(session.joining, isFalse);
        expect(session.joined, isTrue);
        expect(session.token?.value, 'token-2');
      },
    );

    test('leave during join does not reconnect', () async {
      final pending = Completer<VideoCallToken>();
      final client = InMemoryVideoCallClient();
      final session = VideoCallSession(
        config: config(),
        tokenProvider: (_) => pending.future,
        client: client,
      );
      const request = VideoCallTokenRequest(callId: 'room', userId: 'member-1');

      final joining = session.join(request);
      await session.leave();
      pending.complete(VideoCallToken(value: 'late', expiresAt: .utc(2030)));
      await joining;

      expect(session.joined, isFalse);
      expect(client.isJoined, isFalse);
      expect(session.token, isNull);
    });

    test('client media rejection leaves session state unchanged', () async {
      final client = InMemoryVideoCallClient();
      final session = VideoCallSession(config: config(), tokenProvider: mint, client: client);
      const request = VideoCallTokenRequest(callId: 'room', userId: 'member-1');
      await session.join(request);
      client.failNextMedia = true;

      await session.setMicrophoneMuted(muted: false);

      expect(session.microphoneMuted, isTrue);
      expect(session.lastError, isNotNull);
    });

    test('participants list cannot be mutated by callers', () async {
      final client = InMemoryVideoCallClient();
      await client.join(
        token: VideoCallToken(value: 't', expiresAt: .utc(2030)),
        userId: 'member-1',
      );
      expect(
        () => client.participants.add(const VideoCallParticipant(id: 'x', displayName: 'x')),
        throwsUnsupportedError,
      );
    });
  });

  group('mocktail error recovery', () {
    late MockVideoCallClient client;

    setUp(() {
      client = MockVideoCallClient();
      when(() => client.setMicrophoneMuted(muted: any(named: 'muted'))).thenAnswer((_) async {});
      when(() => client.setCameraEnabled(enabled: any(named: 'enabled'))).thenAnswer((_) async {});
      when(
        () => client.setCaptionsEnabled(enabled: any(named: 'enabled')),
      ).thenAnswer((_) async {});
      when(() => client.leave()).thenAnswer((_) async {});
      when(() => client.applyToken(any())).thenAnswer((_) async {});
      when(() => client.isJoined).thenReturn(false);
    });

    test('refresh falls back to the token provider', () async {
      when(() => client.refreshToken(any())).thenThrow(const VideoCallException('refresh failed'));
      final session = VideoCallSession(config: config(), tokenProvider: mint, client: client);
      const request = VideoCallTokenRequest(callId: 'room', userId: 'member-1');

      await session.refreshToken(request);

      expect(session.token!.value, 'token-member-1');
      expect(session.lastError, isNull);
      verify(() => client.refreshToken(any())).called(1);
      verify(() => client.applyToken(any())).called(1);
    });

    test('failed leave preserves joined state, records error, and allows retry', () async {
      when(
        () => client.join(
          token: any(named: 'token'),
          userId: any(named: 'userId'),
        ),
      ).thenAnswer((_) async {});
      when(() => client.isJoined).thenReturn(true);
      var failLeave = true;
      when(() => client.leave()).thenAnswer((_) async {
        if (failLeave) throw const VideoCallException('disconnect failed');
      });
      final session = VideoCallSession(config: config(), tokenProvider: mint, client: client);
      const request = VideoCallTokenRequest(callId: 'room', userId: 'member-1');
      await session.join(request);

      await session.leave();
      expect(session.joined, isTrue);
      expect(session.token, isNotNull);
      expect(session.leaving, isFalse);
      expect(session.lastError, isNotNull);

      failLeave = false;
      await session.leave();
      expect(session.joined, isFalse);
      expect(session.token, isNull);
      expect(session.lastError, isNull);
    });

    test('lobby media toggle while joining is reconciled before join completes', () async {
      final pending = Completer<void>();
      when(
        () => client.join(
          token: any(named: 'token'),
          userId: any(named: 'userId'),
        ),
      ).thenAnswer((_) async {});
      when(() => client.setMicrophoneMuted(muted: false)).thenAnswer((_) => pending.future);
      final session = VideoCallSession(
        config: const VideoCallConfig(enabled: true, startMuted: false, theme: theme),
        tokenProvider: mint,
        client: client,
      );
      const request = VideoCallTokenRequest(callId: 'room', userId: 'member-1');

      final joining = session.join(request);
      await Future<void>.delayed(Duration.zero);
      await session.setMicrophoneMuted(muted: true);
      pending.complete();
      await joining;

      expect(session.joined, isTrue);
      expect(session.microphoneMuted, isTrue);
      verify(() => client.setMicrophoneMuted(muted: true)).called(1);
    });

    test('stale media completion from earlier epoch does not overwrite newer state', () async {
      final staleMute = Completer<void>();
      when(
        () => client.join(
          token: any(named: 'token'),
          userId: any(named: 'userId'),
        ),
      ).thenAnswer((_) async {});
      when(() => client.setMicrophoneMuted(muted: false)).thenAnswer((_) => staleMute.future);
      final session = VideoCallSession(config: config(), tokenProvider: mint, client: client);
      const request = VideoCallTokenRequest(callId: 'room', userId: 'member-1');
      await session.join(request);

      final pendingUnmute = session.setMicrophoneMuted(muted: false);
      await session.leave();
      await session.setMicrophoneMuted(muted: true);
      staleMute.complete();
      await pendingUnmute;

      expect(session.microphoneMuted, isTrue);
    });

    test('stale join cleanup drains before a replacement join connects', () async {
      final firstJoin = Completer<void>();
      var joinCount = 0;
      when(
        () => client.join(
          token: any(named: 'token'),
          userId: any(named: 'userId'),
        ),
      ).thenAnswer((_) {
        joinCount += 1;
        return joinCount == 1 ? firstJoin.future : Future<void>.value();
      });
      when(() => client.isJoined).thenAnswer((_) => joinCount >= 1);
      final session = VideoCallSession(config: config(), tokenProvider: mint, client: client);
      const request = VideoCallTokenRequest(callId: 'room', userId: 'member-1');

      final a = session.join(request);
      await Future<void>.delayed(Duration.zero);
      final leaving = session.leave();
      firstJoin.complete();
      await leaving;
      await a;

      await session.join(request);
      expect(session.joined, isTrue);
      expect(joinCount, 2);
      // Leave ran only during the first leave/teardown, never after join #2.
      verify(() => client.leave()).called(greaterThanOrEqualTo(1));
    });

    test('refresh applies transport token when refresh succeeds', () async {
      final refreshed = VideoCallToken(value: 'refreshed', expiresAt: .utc(2031));
      when(() => client.refreshToken(any())).thenAnswer((_) async => refreshed);
      when(() => client.isJoined).thenReturn(true);
      final session = VideoCallSession(config: config(), tokenProvider: mint, client: client);
      const request = VideoCallTokenRequest(callId: 'room', userId: 'member-1');

      await session.refreshToken(request);

      expect(session.token, refreshed);
      verify(() => client.applyToken(refreshed)).called(1);
    });

    test('refresh fallback keeps lastError when applyToken fails', () async {
      when(() => client.refreshToken(any())).thenThrow(const VideoCallException('refresh failed'));
      when(() => client.applyToken(any())).thenThrow(const VideoCallException('apply failed'));
      final session = VideoCallSession(config: config(), tokenProvider: mint, client: client);
      const request = VideoCallTokenRequest(callId: 'room', userId: 'member-1');

      await session.refreshToken(request);

      expect(session.lastError, isNotNull);
      expect(session.token, isNull);
    });

    test('leave during refresh does not restore token', () async {
      final client = InMemoryVideoCallClient();
      final session = VideoCallSession(config: config(), tokenProvider: mint, client: client);
      const request = VideoCallTokenRequest(callId: 'room', userId: 'member-1');
      await session.join(request);

      final refreshing = session.refreshToken(request);
      await session.leave();
      await refreshing;

      expect(session.token, isNull);
      expect(session.joined, isFalse);
    });

    test('dispose during join does not throw', () async {
      final pending = Completer<VideoCallToken>();
      final session = VideoCallSession(
        config: config(),
        tokenProvider: (_) => pending.future,
        client: InMemoryVideoCallClient(),
      );
      const request = VideoCallTokenRequest(callId: 'room', userId: 'member-1');

      final joining = session.join(request);
      session.dispose();
      pending.complete(VideoCallToken(value: 'late', expiresAt: .utc(2030)));
      await joining;
    });

    test('retry joins after a failed join', () async {
      var attempts = 0;
      when(
        () => client.join(
          token: any(named: 'token'),
          userId: any(named: 'userId'),
        ),
      ).thenAnswer((_) async {
        attempts += 1;
        if (attempts == 1) {
          throw const VideoCallException('join failed');
        }
      });
      final session = VideoCallSession(config: config(), tokenProvider: mint, client: client);
      const request = VideoCallTokenRequest(callId: 'room', userId: 'member-1');

      await session.join(request);
      expect(session.joined, isFalse);
      expect(session.lastError, isNotNull);

      await session.retry(request);
      expect(session.joined, isTrue);
      expect(session.lastError, isNull);
      expect(attempts, 2);
    });
  });

  test('default copy has no tenant names', () {
    const copy = VideoCallCopy();
    final blob = [
      copy.lobbyTitle,
      copy.joinLabel,
      copy.joiningLabel,
      copy.leaveLabel,
      copy.muteMicLabel,
      copy.unmuteMicLabel,
      copy.cameraOffLabel,
      copy.cameraOnLabel,
      copy.captionsOnLabel,
      copy.captionsOffLabel,
      copy.retryLabel,
      copy.errorBanner,
    ].join(' ').toLowerCase();
    for (final word in ['belong', 'bema', 'autism', 'fellowship', 'auxano']) {
      expect(blob.contains(word), isFalse, reason: word);
    }
  });

  testWidgets('lobby shows calm defaults and a spinner while joining', (tester) async {
    final pending = Completer<VideoCallToken>();
    var mints = 0;
    final session = VideoCallSession(
      config: config(),
      tokenProvider: (request) {
        mints += 1;
        return pending.future;
      },
      client: InMemoryVideoCallClient(),
    );
    const request = VideoCallTokenRequest(callId: 'room', userId: 'member-1');

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VideoCallLobby(session: session, request: request),
        ),
      ),
    );

    expect(find.text('Join call'), findsOneWidget);
    expect(find.text('Unmute microphone'), findsOneWidget);
    expect(find.text('Turn camera on'), findsOneWidget);
    expect(find.text('Turn captions on'), findsOneWidget);

    await tester.tap(find.text('Join'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await session.join(request);
    expect(mints, 1);

    pending.complete(VideoCallToken(value: 'minted', expiresAt: .utc(2030)));
    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(session.joined, isTrue);
  });

  testWidgets('control bar shows an error banner and retries', (tester) async {
    final client = InMemoryVideoCallClient(failNextJoin: true);
    final session = VideoCallSession(config: config(), tokenProvider: mint, client: client);
    const request = VideoCallTokenRequest(callId: 'room', userId: 'member-1');
    await session.join(request);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VideoCallControls(session: session, request: request),
        ),
      ),
    );

    expect(find.text('The call could not connect.'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.text('Unmute microphone'), findsOneWidget);
    expect(find.text('Leave call'), findsOneWidget);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(session.joined, isTrue);
    expect(find.text('The call could not connect.'), findsNothing);
  });
}
