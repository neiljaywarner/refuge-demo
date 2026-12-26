import 'dart:async';
import 'dart:convert';

import 'package:demo/src/demo_keys.dart';
import 'package:demo/src/demo_presets.dart';
import 'package:demo/src/demo_shell.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:refuge_core/refuge_core.dart';

void main() {
  group('DemoPreset URI parsing (#171, #160)', () {
    test('maps study-group, run-club, golf-league, and kpop-club query params', () {
      expect(
        DemoPreset.fromUri(.parse('https://demo.refugesite.com/?preset=study-group')),
        DemoPreset.studyGroup,
      );
      expect(
        DemoPreset.fromUri(.parse('https://demo.refugesite.com/?preset=RUN-CLUB')),
        DemoPreset.runClub,
      );
      expect(
        DemoPreset.fromUri(.parse('https://demo.refugesite.com/?preset=golf-league')),
        DemoPreset.golfLeague,
      );
      expect(
        DemoPreset.fromUri(.parse('https://demo.refugesite.com/?preset=kpop-club')),
        DemoPreset.kpopClub,
      );
      expect(
        DemoPreset.fromUri(.parse('https://demo.refugesite.com/?preset=unknown')),
        DemoPreset.maker,
      );
      expect(DemoPreset.fromUri(.parse('https://demo.refugesite.com/')), DemoPreset.maker);
    });
  });

  group('Vertical preset preview UI & isolated DemoLocalStore (#171, #160, #199)', () {
    testWidgets('?preset=study-group renders study rhythm card and honest sample-data banner', (
      tester,
    ) async {
      await tester.pumpWidget(
        DemoApp(initialUri: .parse('https://demo.refugesite.com/?preset=study-group')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Text & Context Study Group'), findsWidgets);
      expect(find.text('Preset preview'), findsOneWidget);
      expect(find.byKey(DemoKeys.sampleDataBanner), findsOneWidget);
      expect(find.text('Sample data, saved in this browser only.'), findsOneWidget);
      expect(find.byKey(DemoKeys.rhythmCard), findsOneWidget);
      expect(find.text('Session 4: Listening Together'), findsOneWidget);
      expect(find.text('Study Episode'), findsOneWidget);
      expect(find.text('Episode Notes'), findsOneWidget);
    });

    testWidgets('?preset=run-club renders pace schedule card, slot selection, and RSVP toggle', (
      tester,
    ) async {
      tester.view.physicalSize = const .new(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        DemoApp(initialUri: .parse('https://demo.refugesite.com/?preset=run-club')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Lakeside Run Club'), findsWidgets);
      expect(find.byKey(DemoKeys.sampleDataBanner), findsOneWidget);
      expect(find.text('Saturday Lakefront 5K & 10K'), findsOneWidget);

      final paceChip = find.text('8:30 min/mi · 4 left');
      expect(paceChip, findsOneWidget);
      await tester.ensureVisible(paceChip);
      await tester.tap(paceChip);
      await tester.pumpAndSettle();

      final rsvpButton = find.text('RSVP Going');
      await tester.ensureVisible(rsvpButton);
      await tester.tap(rsvpButton);
      await tester.pumpAndSettle();

      expect(find.text('Going'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('?preset=golf-league renders tee sheet with full slot disabled', (tester) async {
      await tester.pumpWidget(
        DemoApp(initialUri: .parse('https://demo.refugesite.com/?preset=golf-league')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Meadowbrook Golf League'), findsWidgets);
      expect(find.text('Sunday Morning 9-Hole League'), findsOneWidget);
      expect(find.text('08:00 · 2 left'), findsOneWidget);
      expect(find.text('08:20 · Full'), findsOneWidget);
      expect(find.byKey(DemoKeys.sampleDataBanner), findsOneWidget);
    });

    testWidgets('?preset=kpop-club renders calm watch-party preset with zero trademarks (#160)', (
      tester,
    ) async {
      tester.view.physicalSize = const .new(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        DemoApp(initialUri: .parse('https://demo.refugesite.com/?preset=kpop-club')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Starlight Listening Club'), findsWidgets);
      expect(find.text('Friday Comeback Listening Party'), findsOneWidget);
      expect(find.text('Listening Party'), findsWidgets);
      expect(find.text('Watch Party'), findsNothing);
      expect(find.text('Live countdown · 4 spots open'), findsOneWidget);
      expect(find.byKey(DemoKeys.sampleDataBanner), findsOneWidget);
      expect(find.textContaining('HYBE'), findsNothing);
      expect(find.textContaining('Weverse'), findsNothing);
      expect(find.textContaining('BTS'), findsNothing);

      final tracklistChip = find.text('See the listening plan');
      expect(tracklistChip, findsOneWidget);
      await tester.ensureVisible(tracklistChip);
      await tester.tap(tracklistChip);
      await tester.pumpAndSettle();

      expect(find.byKey(DemoKeys.rhythmNotesSheet), findsOneWidget);
      expect(find.textContaining('synchronized listening queue'), findsOneWidget);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(find.byKey(DemoKeys.rhythmNotesSheet), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'rhythm notes sheet scrolls cleanly on 640x320 landscape at 2.0x text scale (#210)',
      (tester) async {
        tester.view.physicalSize = const .new(640, 320);
        tester.view.devicePixelRatio = 1.0;
        tester.platformDispatcher.textScaleFactorTestValue = 2.0;
        addTearDown(() {
          tester.view.reset();
          tester.platformDispatcher.clearTextScaleFactorTestValue();
        });

        for (final entry in [
          ('kpop-club', 'See the listening plan', 'synchronized listening queue'),
          ('study-group', 'Episode Notes', '5-minute weekly passage summary'),
        ]) {
          await tester.pumpWidget(
            DemoApp(initialUri: .parse('https://demo.refugesite.com/?preset=${entry.$1}')),
          );
          await tester.pumpAndSettle();

          final chip = find.text(entry.$2);
          await tester.ensureVisible(chip);
          await tester.tap(chip);
          await tester.pumpAndSettle();

          expect(find.byKey(DemoKeys.rhythmNotesSheet), findsOneWidget);
          expect(find.textContaining(entry.$3), findsOneWidget);
          final closeButton = find.text('Close');
          await tester.ensureVisible(closeButton);
          await tester.tap(closeButton);
          await tester.pumpAndSettle();
          expect(find.byKey(DemoKeys.rhythmNotesSheet), findsNothing);
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets('switching presets isolates visitor posts per preset key in DemoLocalStore', (
      tester,
    ) async {
      final store = DemoLocalStore.memory();
      await tester.pumpWidget(
        DemoApp(store: store, initialUri: .parse('https://demo.refugesite.com/?preset=run-club')),
      );
      await tester.pumpAndSettle();

      final postInput = find.byKey(DemoKeys.postInput);
      await tester.ensureVisible(postInput);
      await tester.enterText(postInput, 'Bring extra gloves for the lakefront breeze');
      final postSubmit = find.byKey(DemoKeys.postSubmit);
      await tester.ensureVisible(postSubmit);
      await tester.tap(postSubmit);
      await tester.pumpAndSettle();

      expect(find.text('Bring extra gloves for the lakefront breeze'), findsOneWidget);
      expect(store.loadVisitorPosts(scopeKey: 'run-club'), hasLength(1));
      expect(store.loadVisitorPosts(scopeKey: 'golf-league'), isEmpty);
      expect(store.loadVisitorPosts(scopeKey: 'maker'), isEmpty);

      // Switch to golf-league via preset chip — run-club note must NOT leak.
      final golfChip = find.byKey(DemoKeys.presetChip('golf-league'));
      await tester.ensureVisible(golfChip);
      await tester.tap(golfChip);
      await tester.pumpAndSettle();

      expect(find.text('Meadowbrook Golf League'), findsWidgets);
      expect(find.text('Bring extra gloves for the lakefront breeze'), findsNothing);
      expect(find.byKey(DemoKeys.sampleDataBanner), findsOneWidget);

      await tester.ensureVisible(find.byKey(DemoKeys.postInput));
      await tester.enterText(find.byKey(DemoKeys.postInput), 'Looking for a 4th at 08:00');
      await tester.ensureVisible(find.byKey(DemoKeys.postSubmit));
      await tester.tap(find.byKey(DemoKeys.postSubmit));
      await tester.pumpAndSettle();

      expect(find.text('Looking for a 4th at 08:00'), findsOneWidget);
      expect(store.loadVisitorPosts(scopeKey: 'golf-league'), hasLength(1));

      // Switch back to run-club — only the run-club note reappears.
      final runChip = find.byKey(DemoKeys.presetChip('run-club'));
      await tester.ensureVisible(runChip);
      await tester.tap(runChip);
      await tester.pumpAndSettle();

      expect(find.text('Bring extra gloves for the lakefront breeze'), findsOneWidget);
      expect(find.text('Looking for a 4th at 08:00'), findsNothing);

      // Switch to maker — neither preset's notes leak into maker storage.
      final makerChip = find.byKey(DemoKeys.presetChip('maker'));
      await tester.ensureVisible(makerChip);
      await tester.tap(makerChip);
      await tester.pumpAndSettle();

      expect(find.text('Northstar Maker Collective'), findsWidgets);
      expect(find.text('Bring extra gloves for the lakefront breeze'), findsNothing);
      expect(find.text('Looking for a 4th at 08:00'), findsNothing);
    });

    testWidgets(
      'rejects stale maker snapshot completion after switching away and returning (#199)',
      (tester) async {
        final firstRequest = Completer<http.Response>();
        final secondRequest = Completer<http.Response>();
        var calls = 0;

        final client = RefugeDemoApiClient(
          baseUrl: 'https://demo.refugesite.com',
          flavor: .demo,
          httpClient: MockClient((_) {
            calls++;
            return calls == 1 ? firstRequest.future : secondRequest.future;
          }),
        );
        addTearDown(client.dispose);

        await tester.pumpWidget(DemoApp(client: client, store: DemoLocalStore.memory()));
        await tester.pump();
        expect(calls, 1);

        // Switch away to run-club, then back to maker (starts request B).
        await tester.tap(find.byKey(DemoKeys.presetChip('run-club')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(DemoKeys.presetChip('maker')));
        await tester.pump();
        expect(calls, 2);

        // Request B finishes first with live data.
        secondRequest.complete(http.Response(jsonEncode(_freshMakerPayload), 200));
        await tester.pumpAndSettle();
        expect(find.text('Fresh Live Maker Post'), findsOneWidget);
        expect(find.text('Offline preview'), findsNothing);

        // Request A completes late with an error (which client turns into offline fallback).
        firstRequest.complete(http.Response('upstream error', 503));
        await tester.pumpAndSettle();

        // Generation guard rejects stale request A so Fresh Live Maker Post remains intact.
        expect(find.text('Fresh Live Maker Post'), findsOneWidget);
        expect(find.text('Offline preview'), findsNothing);
      },
    );
  });
}

const _freshMakerPayload = {
  'flavor': 'demo',
  'displayName': 'Fresh Live Demo',
  'personas': [
    {
      'id': 'p1',
      'handle': '@fresh',
      'displayName': 'Taylor Reed',
      'roleLabel': 'Member',
      'avatarColor': '#0F766E',
      'bio': 'Fictional bio',
    },
  ],
  'posts': [
    {
      'id': 'post-fresh',
      'authorId': 'p1',
      'authorName': 'Taylor Reed',
      'authorHandle': '@fresh',
      'spaceName': 'Show & Tell',
      'title': 'Fresh Live Maker Post',
      'body': 'Live DB post from request B',
      'createdAt': '2026-12-25T07:00:00Z',
    },
  ],
  'calls': <Object?>[],
};
