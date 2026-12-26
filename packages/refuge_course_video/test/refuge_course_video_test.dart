import 'dart:async';
import 'dart:io';

// Keep the Flutter SDK import for compatibility with older Flutter releases.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:refuge_course_video/refuge_course_video.dart';

void main() {
  const sampleId = 'DS00Spx1CV902MCtPj5WknGlR102V5HFkDe';

  CourseVideoTenantConfig tenant({
    required String slug,
    bool enabled = true,
    String? playbackHost,
    String? thumbnailHost,
    CourseVideoCalmDefaults calm = const CourseVideoCalmDefaults(),
  }) => CourseVideoTenantConfig(
    tenantSlug: slug,
    enabled: enabled,
    playbackHost: playbackHost,
    thumbnailHost: thumbnailHost,
    calm: calm,
  );

  CourseVideoSurfaceRequest? lastSurface;

  Widget fakeSurface(BuildContext context, CourseVideoSurfaceRequest request) {
    lastSurface = request;
    return ColoredBox(
      key: const Key('course_video_test_surface'),
      color: const Color(0xFF000000),
      child: Text(request.playbackUri.toString()),
    );
  }

  Widget app({
    required CourseVideoTenantConfig config,
    required CourseVideoSource source,
    String lessonTitle = 'Lesson 1: Welcome',
    CourseVideoSurfaceBuilder? surfaceBuilder,
  }) => MaterialApp(
    home: Scaffold(
      body: SingleChildScrollView(
        child: CourseVideoPlayer(
          config: config,
          source: source,
          lessonTitle: lessonTitle,
          surfaceBuilder: surfaceBuilder ?? fakeSurface,
        ),
      ),
    ),
  );

  group('tenant isolation', () {
    test('registry returns each tenant config by slug', () {
      final registry = CourseVideoTenantRegistry([
        tenant(slug: 'alpha', playbackHost: 'media.alpha.example'),
        tenant(slug: 'beta', enabled: false, playbackHost: 'media.beta.example'),
      ]);

      expect(registry.configFor('alpha')!.playbackHost, 'media.alpha.example');
      expect(registry.configFor('beta')!.enabled, isFalse);
      expect(registry.configFor('beta')!.playbackHost, 'media.beta.example');
      expect(registry.configFor('gamma'), isNull);
    });

    test('copyWith on one tenant does not change another', () {
      final alpha = tenant(slug: 'alpha', playbackHost: 'media.alpha.example');
      final beta = tenant(slug: 'beta', playbackHost: 'media.beta.example');
      final updated = alpha.copyWith(playbackHost: 'cdn.alpha.example');

      expect(updated.playbackHost, 'cdn.alpha.example');
      expect(alpha.playbackHost, 'media.alpha.example');
      expect(beta.playbackHost, 'media.beta.example');
    });

    test('duplicate slugs are rejected', () {
      expect(
        () => CourseVideoTenantRegistry([tenant(slug: 'alpha'), tenant(slug: 'Alpha')]),
        throwsArgumentError,
      );
    });

    test('invalid tenant slug is rejected', () {
      expect(() => tenant(slug: '../etc'), throwsArgumentError);
      expect(() => tenant(slug: ''), throwsArgumentError);
    });
  });

  group('feature gate', () {
    test('disabled tenant constructs no runtime', () {
      var builds = 0;
      final gate = CourseVideoFeatureGate(
        config: tenant(slug: 'alpha', enabled: false),
        createRuntime: (config) {
          builds += 1;
          return CourseVideoRuntime(config);
        },
      );

      expect(gate.open(), isNull);
      expect(builds, 0);
    });

    test('enabled tenant constructs one runtime', () {
      var builds = 0;
      final gate = CourseVideoFeatureGate(
        config: tenant(slug: 'alpha'),
        createRuntime: (config) {
          builds += 1;
          return CourseVideoRuntime(config);
        },
      );

      expect(gate.open(), isNotNull);
      expect(builds, 1);
    });
  });

  group('sanitizeCourseVideoPlaybackId', () {
    test('accepts a trimmed alphanumeric playback id', () {
      expect(sanitizeCourseVideoPlaybackId('  $sampleId  '), sampleId);
    });

    test('rejects empty, short, and unsafe playback ids', () {
      expect(sanitizeCourseVideoPlaybackId(null), isNull);
      expect(sanitizeCourseVideoPlaybackId(''), isNull);
      expect(sanitizeCourseVideoPlaybackId('   '), isNull);
      expect(sanitizeCourseVideoPlaybackId('short'), isNull);
      expect(sanitizeCourseVideoPlaybackId('../etc/passwd'), isNull);
      expect(sanitizeCourseVideoPlaybackId('abc/defghi'), isNull);
      expect(sanitizeCourseVideoPlaybackId('id with spaces'), isNull);
      expect(sanitizeCourseVideoPlaybackId('id.m3u8xxxx'), isNull);
      expect(sanitizeCourseVideoPlaybackId('https://evil.example/x'), isNull);
      expect(sanitizeCourseVideoPlaybackId('id?token=secret'), isNull);
    });
  });

  group('URL building', () {
    test('builds playback and thumbnail URLs for a valid playback id', () {
      final playback = const CourseVideoSource(playbackId: sampleId).resolve(tenant(slug: 'alpha'));
      expect(playback.isConfigured, isTrue);
      expect(playback.playbackUri, Uri.parse('https://stream.mux.com/$sampleId.m3u8'));
      expect(playback.thumbnailUri, Uri.parse('https://image.mux.com/$sampleId/thumbnail.jpg'));
    });

    test('uses tenant playback and thumbnail hosts when supplied', () {
      final playback = const CourseVideoSource(playbackId: sampleId).resolve(
        tenant(
          slug: 'alpha',
          playbackHost: 'media.alpha.example',
          thumbnailHost: 'img.alpha.example',
        ),
      );
      expect(playback.playbackUri, Uri.parse('https://media.alpha.example/$sampleId.m3u8'));
      expect(playback.thumbnailUri, Uri.parse('https://img.alpha.example/$sampleId/thumbnail.jpg'));
    });

    test('prefers a valid playback id over videoUrl', () {
      final playback = const CourseVideoSource(
        playbackId: sampleId,
        videoUrl: 'https://cdn.example/lesson.mp4',
        durationSeconds: 95,
      ).resolve(tenant(slug: 'alpha'));
      expect(playback.playbackUri, Uri.parse('https://stream.mux.com/$sampleId.m3u8'));
      expect(playback.durationLabel, '1:35');
    });

    test('falls back to a sanitized HTTPS videoUrl', () {
      final playback = const CourseVideoSource(
        playbackId: 'bad/id',
        videoUrl: 'https://cdn.example/lesson.mp4',
      ).resolve(tenant(slug: 'alpha'));
      expect(playback.thumbnailUri, isNull);
      expect(playback.playbackUri, Uri.parse('https://cdn.example/lesson.mp4'));
    });
  });

  group('invalid input and offline fallback', () {
    test('missing or invalid ids resolve to the offline stub', () {
      final config = tenant(slug: 'alpha');
      expect(CourseVideoSource.unconfigured.resolve(config).isConfigured, isFalse);
      expect(const CourseVideoSource(playbackId: '../secret').resolve(config).playbackUri, isNull);
      expect(CourseVideoSource.unconfigured.resolve(config).thumbnailUri, isNull);
    });

    test('non-HTTPS and credentialed URLs are rejected', () {
      expect(sanitizeCourseVideoUrl('https://cdn.example/lesson.mp4'), isNotNull);
      expect(sanitizeCourseVideoUrl('http://cdn.example/lesson.mp4'), isNull);
      expect(sanitizeCourseVideoUrl('javascript:alert(1)'), isNull);
      expect(sanitizeCourseVideoUrl('file:///tmp/lesson.mp4'), isNull);
      expect(sanitizeCourseVideoUrl('https://user:pass@cdn.example/lesson.mp4'), isNull);
      expect(
        const CourseVideoSource(
          videoUrl: 'http://cdn.example/lesson.mp4',
        ).resolve(tenant(slug: 'alpha')).isConfigured,
        isFalse,
      );
    });

    test('disabled tenant resolve returns the offline stub', () {
      final playback = const CourseVideoSource(
        playbackId: sampleId,
      ).resolve(tenant(slug: 'alpha', enabled: false));
      expect(playback.isConfigured, isFalse);
      expect(playback.playbackUri, isNull);
    });

    test('invalid playback hosts are rejected', () {
      expect(
        () => tenant(slug: 'alpha', playbackHost: 'http://media.example'),
        throwsArgumentError,
      );
      expect(() => tenant(slug: 'alpha', thumbnailHost: 'not a host'), throwsArgumentError);
    });
  });

  test('default copy has no tenant names', () {
    const copy = CourseVideoCopy();
    final blob = [
      copy.title,
      copy.playLabel,
      copy.playSemantics,
      copy.playingMessage,
      copy.fallbackMessage,
      copy.previewPlaceholderMessage,
      copy.offlinePreviewMessage,
      copy.disabledMessage,
    ].join(' ').toLowerCase();
    for (final word in ['belong', 'bema', 'auxano', 'mux']) {
      expect(blob.contains(word), isFalse, reason: word);
    }
  });

  test('calm defaults keep autoplay off', () {
    expect(const CourseVideoCalmDefaults().autoplay, isFalse);
    expect(tenant(slug: 'alpha').calm.startMuted, isTrue);
  });

  testWidgets('disabled tenant renders no player card', (tester) async {
    await tester.pumpWidget(
      app(
        config: tenant(slug: 'alpha', enabled: false),
        source: const CourseVideoSource(playbackId: sampleId),
      ),
    );

    expect(find.byType(Card), findsNothing);
    expect(find.text('Play'), findsNothing);
    expect(find.bySemanticsIdentifier(CourseVideoPlayer.cardSemanticsId), findsNothing);
  });

  testWidgets('unconfigured playback renders the offline fallback stub', (tester) async {
    await tester.pumpWidget(
      app(
        config: tenant(slug: 'alpha'),
        source: CourseVideoSource.unconfigured,
      ),
    );

    expect(find.bySemanticsIdentifier(CourseVideoPlayer.cardSemanticsId), findsOneWidget);
    expect(find.bySemanticsIdentifier(CourseVideoPlayer.fallbackSemanticsId), findsOneWidget);
    expect(find.text(const CourseVideoCopy().fallbackMessage), findsOneWidget);
    expect(find.text('Play'), findsNothing);
    final fallbackSemantics = tester.widget<Semantics>(
      find.bySemanticsIdentifier(CourseVideoPlayer.fallbackSemanticsId),
    );
    expect(fallbackSemantics.properties.label, isNull);
    expect(fallbackSemantics.properties.liveRegion, isTrue);
  });

  testWidgets('invalid playback id falls back without crashing', (tester) async {
    await tester.pumpWidget(
      app(
        config: tenant(slug: 'alpha'),
        source: const CourseVideoSource(playbackId: '../secret'),
      ),
    );

    expect(find.text(const CourseVideoCopy().fallbackMessage), findsOneWidget);
    expect(find.text('Play'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('configured playback shows preview, duration, and play', (tester) async {
    await tester.pumpWidget(
      app(
        config: tenant(slug: 'alpha'),
        source: const CourseVideoSource(playbackId: sampleId, durationSeconds: 95),
      ),
    );

    expect(find.text('Lesson video'), findsOneWidget);
    expect(find.text('Duration 1:35'), findsOneWidget);
    expect(find.text('Play'), findsOneWidget);
    expect(find.bySemanticsIdentifier(CourseVideoPlayer.playSemanticsId), findsOneWidget);
    expect(find.text(const CourseVideoCopy().fallbackMessage), findsNothing);
    expect(find.text(const CourseVideoCopy().playingMessage), findsNothing);
  });

  testWidgets('play starts a playback surface for a configured source', (tester) async {
    lastSurface = null;
    await tester.pumpWidget(
      app(
        config: tenant(slug: 'alpha'),
        source: const CourseVideoSource(playbackId: sampleId),
      ),
    );

    expect(find.byKey(const Key('course_video_test_surface')), findsNothing);
    expect(lastSurface, isNull);

    await tester.tap(find.text('Play'));
    await tester.pump();

    expect(find.byKey(const Key('course_video_test_surface')), findsOneWidget);
    expect(lastSurface?.playbackUri, Uri.parse('https://stream.mux.com/$sampleId.m3u8'));
    expect(lastSurface?.playing, isTrue);
    expect(lastSurface?.muted, isTrue);
    expect(find.text(const CourseVideoCopy().playingMessage), findsWidgets);
    expect(find.bySemanticsIdentifier(CourseVideoPlayer.playerSemanticsId), findsWidgets);
    expect(find.text('Play'), findsNothing);
    final playerStatus = tester.widget<Semantics>(
      find.ancestor(
        of: find.text(const CourseVideoCopy().playingMessage),
        matching: find.bySemanticsIdentifier(CourseVideoPlayer.playerSemanticsId),
      ),
    );
    expect(playerStatus.properties.label, isNull);
    expect(playerStatus.properties.liveRegion, isTrue);
  });

  testWidgets('null thumbnail uses the neutral preview label, not offline', (tester) async {
    await tester.pumpWidget(
      app(
        config: tenant(slug: 'alpha'),
        source: const CourseVideoSource(videoUrl: 'https://cdn.example/lesson.mp4'),
      ),
    );

    expect(
      find.bySemanticsLabel(const CourseVideoCopy().previewPlaceholderMessage),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel(const CourseVideoCopy().offlinePreviewMessage), findsNothing);
  });

  testWidgets('loading thumbnail uses the neutral preview label, not offline', (tester) async {
    debugNetworkImageHttpClientProvider = _PendingHttpClient.new;
    try {
      await tester.pumpWidget(
        app(
          config: tenant(slug: 'alpha', thumbnailHost: 'img.loading.example'),
          source: const CourseVideoSource(playbackId: sampleId),
        ),
      );
      await tester.pump();

      expect(find.byType(Image), findsOneWidget);
      expect(
        find.bySemanticsLabel(const CourseVideoCopy().previewPlaceholderMessage),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel(const CourseVideoCopy().offlinePreviewMessage), findsNothing);
    } finally {
      debugNetworkImageHttpClientProvider = null;
    }
  });

  testWidgets('thumbnail load error uses the offline preview label', (tester) async {
    await tester.pumpWidget(
      app(
        config: tenant(slug: 'alpha'),
        source: const CourseVideoSource(playbackId: sampleId),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.bySemanticsLabel(const CourseVideoCopy().offlinePreviewMessage), findsOneWidget);
    expect(find.bySemanticsLabel(const CourseVideoCopy().previewPlaceholderMessage), findsNothing);
  });

  testWidgets('play starts a playback surface for a valid HTTPS videoUrl', (tester) async {
    lastSurface = null;
    await tester.pumpWidget(
      app(
        config: tenant(slug: 'alpha'),
        source: const CourseVideoSource(videoUrl: 'https://cdn.example/lesson.mp4'),
      ),
    );

    await tester.tap(find.text('Play'));
    await tester.pump();

    expect(find.byKey(const Key('course_video_test_surface')), findsOneWidget);
    expect(lastSurface?.playbackUri, Uri.parse('https://cdn.example/lesson.mp4'));
    expect(lastSurface?.playing, isTrue);
  });

  testWidgets('unconfigured sources keep the stub and never start a surface', (tester) async {
    lastSurface = null;
    await tester.pumpWidget(
      app(
        config: tenant(slug: 'alpha'),
        source: CourseVideoSource.unconfigured,
      ),
    );

    expect(find.bySemanticsIdentifier(CourseVideoPlayer.fallbackSemanticsId), findsOneWidget);
    expect(find.byKey(const Key('course_video_test_surface')), findsNothing);
    expect(lastSurface, isNull);
    expect(find.text('Play'), findsNothing);
  });

  testWidgets('autoplay starts the surface only when the tenant opts in', (tester) async {
    lastSurface = null;
    await tester.pumpWidget(
      app(
        config: tenant(slug: 'alpha'),
        source: const CourseVideoSource(playbackId: sampleId),
      ),
    );
    expect(find.text('Play'), findsOneWidget);
    expect(lastSurface, isNull);

    await tester.pumpWidget(
      app(
        config: tenant(slug: 'alpha', calm: const CourseVideoCalmDefaults(autoplay: true)),
        source: const CourseVideoSource(playbackId: sampleId),
      ),
    );
    await tester.pump();

    expect(find.byKey(const Key('course_video_test_surface')), findsOneWidget);
    expect(lastSurface?.playing, isTrue);
    expect(find.text('Play'), findsNothing);
  });

  testWidgets('tenant config host changes refresh the poster URL', (tester) async {
    await tester.pumpWidget(
      app(
        config: tenant(slug: 'alpha', thumbnailHost: 'img.alpha.example'),
        source: const CourseVideoSource(playbackId: sampleId),
      ),
    );

    var image = tester.widget<Image>(find.byType(Image));
    expect((image.image as NetworkImage).url, contains('img.alpha.example'));

    await tester.pumpWidget(
      app(
        config: tenant(slug: 'alpha', thumbnailHost: 'cdn.alpha.example'),
        source: const CourseVideoSource(playbackId: sampleId),
      ),
    );
    await tester.pump();

    image = tester.widget<Image>(find.byType(Image));
    expect((image.image as NetworkImage).url, contains('cdn.alpha.example'));
  });

  testWidgets('changing the lesson source resets playback', (tester) async {
    lastSurface = null;
    await tester.pumpWidget(
      app(
        config: tenant(slug: 'alpha'),
        source: const CourseVideoSource(playbackId: sampleId),
        lessonTitle: 'Lesson 1: Welcome',
      ),
    );
    await tester.tap(find.text('Play'));
    await tester.pump();
    expect(find.byKey(const Key('course_video_test_surface')), findsOneWidget);

    await tester.pumpWidget(
      app(
        config: tenant(slug: 'alpha'),
        source: const CourseVideoSource(videoUrl: 'https://cdn.example/lesson-b.mp4'),
        lessonTitle: 'Lesson 2: Next',
      ),
    );
    await tester.pump();

    expect(find.text('Play'), findsOneWidget);
    expect(find.byKey(const Key('course_video_test_surface')), findsNothing);
    expect(find.text(const CourseVideoCopy().playingMessage), findsNothing);
  });

  testWidgets('large text on a narrow surface does not overflow', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      app(
        config: tenant(slug: 'alpha'),
        source: const CourseVideoSource(playbackId: sampleId, durationSeconds: 95),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Lesson video'), findsOneWidget);
    expect(find.text('Play'), findsOneWidget);
  });
}

class _PendingHttpClient extends Fake implements HttpClient {
  @override
  Future<HttpClientRequest> getUrl(Uri url) => Completer<HttpClientRequest>().future;
}
