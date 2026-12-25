// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:refuge_ui/refuge_ui.dart';

void main() {
  const stillUrl = 'https://media.example/calm/still.gif';
  const animUrl = 'https://media.example/calm/anim.gif';

  Widget testImageBuilder(BuildContext context, String url, {required bool isPlaying}) =>
      Center(child: Text('${isPlaying ? 'PLAYING' : 'STILL'}:$url'));

  testWidgets('renders still preview by default and toggles to animated on tap', (tester) async {
    final states = <bool>[];

    await tester.pumpWidget(
      MaterialApp(
        theme: SensoryThemeData.getTheme(.sage),
        home: Scaffold(
          body: CalmGifPreview(
            stillUrl: stillUrl,
            animatedUrl: animUrl,
            title: 'Peaceful wave',
            imageBuilder: testImageBuilder,
            onPlayingChanged: states.add,
          ),
        ),
      ),
    );

    expect(find.text('STILL:$stillUrl'), findsOneWidget);
    expect(find.text('GIF · Tap to play'), findsOneWidget);
    expect(states, isEmpty);

    await tester.tap(find.byType(CalmGifPreview));
    await tester.pump();

    expect(find.text('PLAYING:$animUrl'), findsOneWidget);
    expect(find.text('Pause GIF'), findsOneWidget);
    expect(states, [true]);

    await tester.tap(find.byType(CalmGifPreview));
    await tester.pump();

    expect(find.text('STILL:$stillUrl'), findsOneWidget);
    expect(find.text('GIF · Tap to play'), findsOneWidget);
    expect(states, [true, false]);
  });

  testWidgets('honors MediaQuery.disableAnimationsOf and stays strictly still on tap', (
    tester,
  ) async {
    var tappedCount = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: SensoryThemeData.getTheme(.clean),
        home: MediaQuery(
          data: const .new(disableAnimations: true),
          child: Scaffold(
            body: CalmGifPreview(
              stillUrl: stillUrl,
              animatedUrl: animUrl,
              title: 'Quiet lantern',
              imageBuilder: testImageBuilder,
              onPlayingChanged: (_) => tappedCount++,
            ),
          ),
        ),
      ),
    );

    expect(find.text('STILL:$stillUrl'), findsOneWidget);
    expect(find.text('GIF · Still'), findsOneWidget);

    await tester.tap(find.byType(CalmGifPreview));
    await tester.pump();

    expect(find.text('STILL:$stillUrl'), findsOneWidget);
    expect(tappedCount, 0);
  });

  testWidgets('honors platform Reduce Motion and stops active playback immediately', (
    tester,
  ) async {
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final states = <bool>[];

    await tester.pumpWidget(
      MaterialApp(
        theme: SensoryThemeData.getTheme(.sage),
        home: Scaffold(
          body: CalmGifPreview(
            stillUrl: stillUrl,
            animatedUrl: animUrl,
            title: 'Calm ocean',
            imageBuilder: testImageBuilder,
            onPlayingChanged: states.add,
          ),
        ),
      ),
    );

    await tester.tap(find.byType(CalmGifPreview));
    await tester.pump();
    expect(find.text('PLAYING:$animUrl'), findsOneWidget);

    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      reduceMotion: true,
    );
    await tester.pump();

    expect(find.text('STILL:$stillUrl'), findsOneWidget);
    expect(find.text('GIF · Still'), findsOneWidget);
    expect(states, [true, false]);

    await tester.tap(find.byType(CalmGifPreview));
    await tester.pump();
    expect(find.text('STILL:$stillUrl'), findsOneWidget);
  });

  testWidgets('resets to still when media URLs change', (tester) async {
    const nextStill = 'https://media.example/next/still.gif';
    const nextAnim = 'https://media.example/next/anim.gif';

    Widget buildHost(String s, String a) => MaterialApp(
      theme: SensoryThemeData.getTheme(.sage),
      home: Scaffold(
        body: CalmGifPreview(stillUrl: s, animatedUrl: a, imageBuilder: testImageBuilder),
      ),
    );

    await tester.pumpWidget(buildHost(stillUrl, animUrl));
    await tester.tap(find.byType(CalmGifPreview));
    await tester.pump();
    expect(find.text('PLAYING:$animUrl'), findsOneWidget);

    await tester.pumpWidget(buildHost(nextStill, nextAnim));
    await tester.pump();
    expect(find.text('STILL:$nextStill'), findsOneWidget);
  });
}
