import 'package:demo/src/demo_keys.dart';
import 'package:demo/src/demo_presets.dart';
import 'package:demo/src/demo_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DemoPreset URI parsing (#171)', () {
    test('maps study-group, run-club, and golf-league query params and falls back to maker', () {
      expect(
        DemoPreset.fromUri(Uri.parse('https://demo.refugesite.com/?preset=study-group')),
        DemoPreset.studyGroup,
      );
      expect(
        DemoPreset.fromUri(Uri.parse('https://demo.refugesite.com/?preset=RUN-CLUB')),
        DemoPreset.runClub,
      );
      expect(
        DemoPreset.fromUri(Uri.parse('https://demo.refugesite.com/?preset=golf-league')),
        DemoPreset.golfLeague,
      );
      expect(
        DemoPreset.fromUri(Uri.parse('https://demo.refugesite.com/?preset=unknown')),
        DemoPreset.maker,
      );
      expect(DemoPreset.fromUri(Uri.parse('https://demo.refugesite.com/')), DemoPreset.maker);
    });
  });

  group('Vertical preset preview UI & isolated DemoLocalStore (#171)', () {
    testWidgets('?preset=study-group renders study rhythm card and honest sample-data banner', (
      tester,
    ) async {
      await tester.pumpWidget(
        DemoApp(initialUri: Uri.parse('https://demo.refugesite.com/?preset=study-group')),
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
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        DemoApp(initialUri: Uri.parse('https://demo.refugesite.com/?preset=run-club')),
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
        DemoApp(initialUri: Uri.parse('https://demo.refugesite.com/?preset=golf-league')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Meadowbrook Golf League'), findsWidgets);
      expect(find.text('Sunday Morning 9-Hole League'), findsOneWidget);
      expect(find.text('08:00 · 2 left'), findsOneWidget);
      expect(find.text('08:20 · Full'), findsOneWidget);
      expect(find.byKey(DemoKeys.sampleDataBanner), findsOneWidget);
    });

    testWidgets('switching presets isolates visitor posts per preset key in DemoLocalStore', (
      tester,
    ) async {
      final store = DemoLocalStore.memory();
      await tester.pumpWidget(
        DemoApp(
          store: store,
          initialUri: Uri.parse('https://demo.refugesite.com/?preset=run-club'),
        ),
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
  });
}
