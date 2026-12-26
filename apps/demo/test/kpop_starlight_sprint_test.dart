import 'package:demo/src/demo_keys.dart';
import 'package:demo/src/demo_moderation_preview.dart';
import 'package:demo/src/demo_shell.dart';
import 'package:demo/src/kpop_club_preset_extras.dart';
import 'package:demo/src/music_club_listening_party.dart';
import 'package:demo/src/refuge_preteen_safety_preview.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:refuge_ui/refuge_ui.dart';

const _kpopUri = 'https://demo.refugesite.com/?preset=kpop-club';
const _spoilerTitle = 'Spoiler: chorus harmony stack after the second verse';
const _reportTitle = 'Friday comeback countdown: pick your listening wave above';

Future<void> _pumpKpop(WidgetTester tester, {Size size = const Size(390, 844)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(DemoApp(store: DemoLocalStore.memory(), initialUri: .parse(_kpopUri)));
  await tester.pumpAndSettle();
}

void _expectNoOverlap(WidgetTester tester, Finder a, Finder b) {
  final first = tester.getRect(a);
  final second = tester.getRect(b);
  expect(first.overlaps(second), isFalse);
}

double _contrastRatio(Color a, Color b) {
  double linear(double channel) =>
      channel <= 0.03928 ? channel / 12.92 : math.pow((channel + 0.055) / 1.055, 2.4).toDouble();
  double luminance(Color color) =>
      0.2126 * linear(color.r) + 0.7152 * linear(color.g) + 0.0722 * linear(color.b);
  final lighter = math.max(luminance(a), luminance(b));
  final darker = math.min(luminance(a), luminance(b));
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  group('K-pop Starlight sprint (Part of #212)', () {
    testWidgets('mood chips on OrganizerSpotlightCard update selection cleanly', (tester) async {
      await _pumpKpop(tester);

      final cozy = find.byKey(OrganizerSpotlightKeys.moodChip('cozy'));
      await tester.ensureVisible(cozy);
      expect(tester.widget<FilterChip>(cozy).selected, isFalse);
      expect(find.text('Cozy · 6'), findsOneWidget);

      await tester.tap(cozy);
      await tester.pumpAndSettle();

      expect(tester.widget<FilterChip>(cozy).selected, isTrue);
      expect(find.text('Cozy · 7'), findsOneWidget);
      expect(tester.widget<FilterChip>(cozy).onSelected, isNotNull);

      await tester.tap(cozy);
      await tester.pumpAndSettle();
      expect(tester.widget<FilterChip>(cozy).selected, isFalse);
      expect(find.text('Cozy · 6'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('compact Attach Media playing text never overlaps Pause GIF', (tester) async {
      for (final size in const [Size(390, 844), Size(1280, 900)]) {
        await _pumpKpop(tester, size: size);

        final attach = find.byKey(DemoKeys.postAttachMedia);
        await tester.ensureVisible(attach);
        await tester.tap(attach);
        await tester.pumpAndSettle();

        expect(find.byType(AttachMediaSheet), findsOneWidget);
        final preview = find.descendant(
          of: find.byType(AttachMediaSheet),
          matching: find.byType(CalmGifPreview),
        );
        await tester.ensureVisible(preview.first);
        await tester.tap(preview.first);
        await tester.pumpAndSettle();

        final playing = find.text('Playing calm sample loop');
        final pause = find.text('Pause GIF');
        expect(playing, findsWidgets);
        expect(pause, findsWidgets);
        _expectNoOverlap(tester, playing.first, pause.first);
        expect(tester.takeException(), isNull);

        await tester.tapAt(const Offset(8, 8));
        await tester.pumpAndSettle();
      }
    });

    testWidgets('Starlight banner, space tints, countdown, and Hide Spoilers work at 390x844', (
      tester,
    ) async {
      await _pumpKpop(tester);

      expect(find.byKey(KpopClubPresetKeys.starlightBanner), findsOneWidget);
      expect(find.byKey(KpopClubPresetKeys.inviteOnlyPill), findsOneWidget);
      expect(find.byKey(KpopClubPresetKeys.rolePill), findsOneWidget);
      expect(find.text('Invite-Only'), findsWidgets);
      expect(
        find.descendant(of: find.byKey(KpopClubPresetKeys.rolePill), matching: find.text('Member')),
        findsOneWidget,
      );

      final title = tester.widget<Text>(
        find.descendant(
          of: find.byKey(KpopClubPresetKeys.starlightBanner),
          matching: find.text('Starlight Listening Club'),
        ),
      );
      final sample = tester.widget<Text>(find.byKey(DemoKeys.sampleDataBanner));
      expect(title.style?.color, kKpopStarlightPearl);
      expect(sample.style?.color, kKpopStarlightPearl);
      expect(_contrastRatio(kKpopStarlightPearl, kKpopStarlightHeader), greaterThanOrEqualTo(4.5));

      void expectRoleChipContrast(Key key) {
        final chip = tester.widget<ChoiceChip>(find.byKey(key));
        final foreground = chip.labelStyle?.color;
        final background = chip.selected ? chip.selectedColor : chip.backgroundColor;
        expect(foreground, isNotNull);
        expect(background, isNotNull);
        expect(_contrastRatio(foreground!, background!), greaterThanOrEqualTo(4.5));
      }

      expectRoleChipContrast(DemoKeys.roleMember);
      expectRoleChipContrast(DemoKeys.roleOrganizer);

      await tester.ensureVisible(find.byKey(DemoKeys.roleOrganizer));
      await tester.tap(find.byKey(DemoKeys.roleOrganizer));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(KpopClubPresetKeys.rolePill),
          matching: find.text('Organizer'),
        ),
        findsOneWidget,
      );
      expectRoleChipContrast(DemoKeys.roleMember);
      expectRoleChipContrast(DemoKeys.roleOrganizer);
      await tester.ensureVisible(find.byKey(DemoKeys.roleMember));
      await tester.tap(find.byKey(DemoKeys.roleMember));
      await tester.pumpAndSettle();

      for (final space in ['Announcements', 'Comeback Lounge', 'Listening Party', 'Fan Art']) {
        final header = find.byKey(KpopClubPresetKeys.spaceHeader(space));
        await tester.ensureVisible(header);
        expect(header, findsOneWidget);
      }

      final countdown = find.byKey(KpopClubPresetKeys.countdownChip);
      await tester.ensureVisible(countdown);
      expect(countdown, findsOneWidget);
      expect(
        find.descendant(of: find.byKey(OrganizerSpotlightKeys.card), matching: countdown),
        findsOneWidget,
      );
      expect(find.text('Comeback in 2d 4h 30m'), findsOneWidget);

      expect(find.byKey(KpopClubPresetKeys.hideSpoilersToggle), findsOneWidget);
      expect(find.byKey(KpopClubPresetKeys.spoilerBody('kp-post-spoiler')), findsOneWidget);
      expect(find.text('Spoiler hidden · tap to reveal'), findsOneWidget);

      final reveal = find.byKey(KpopClubPresetKeys.spoilerBody('kp-post-spoiler'));
      await tester.ensureVisible(reveal);
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(reveal),
        matchesSemantics(
          isButton: true,
          hasTapAction: true,
          label: 'Spoiler hidden, tap to reveal',
        ),
      );
      await tester.tap(reveal);
      await tester.pumpAndSettle();

      expect(find.byKey(KpopClubPresetKeys.spoilerBody('kp-post-spoiler')), findsNothing);
      expect(find.text(_spoilerTitle), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('music-club Listening Party card renders a tracklist and adds a fan note', (
      tester,
    ) async {
      await _pumpKpop(tester);

      final card = find.byKey(MusicClubListeningPartyKeys.card);
      await tester.ensureVisible(card);
      expect(card, findsOneWidget);
      expect(find.text('Listening Party & Tracklist Notes'), findsOneWidget);
      expect(find.textContaining('Harbor lights chorus'), findsOneWidget);

      final note = find.byKey(MusicClubListeningPartyKeys.noteInput);
      await tester.ensureVisible(note);
      await tester.enterText(note, 'Soft landing after the chorus.');
      await tester.ensureVisible(find.byKey(MusicClubListeningPartyKeys.addNote));
      await tester.tap(find.byKey(MusicClubListeningPartyKeys.addNote));
      await tester.pumpAndSettle();

      expect(find.text('1:12 · Soft landing after the chorus.'), findsOneWidget);
      expect(find.textContaining('Harbor lights chorus'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Member Report Post lands in the Organizer Queue demo preview', (tester) async {
      await _pumpKpop(tester);

      expect(find.byKey(RefugeSafetyPreviewKeys.dmGuardrails), findsOneWidget);
      expect(find.text('DM Guardrails: Organizer-Approved Only · Demo preview'), findsOneWidget);
      expect(find.byKey(RefugeSafetyPreviewKeys.organizerQueue), findsNothing);

      final report = find.byKey(RefugeSafetyPreviewKeys.reportPost('kp-post-1'));
      await tester.ensureVisible(report);
      await tester.tap(report);
      await tester.pumpAndSettle();

      final organizer = find.byKey(DemoKeys.roleOrganizer);
      await tester.ensureVisible(organizer);
      await tester.tap(organizer);
      await tester.pumpAndSettle();

      final queue = find.byKey(RefugeSafetyPreviewKeys.organizerQueue);
      await tester.ensureVisible(queue);
      expect(queue, findsOneWidget);
      expect(find.descendant(of: queue, matching: find.text(_reportTitle)), findsOneWidget);

      final dismiss = find.byKey(RefugeSafetyPreviewKeys.dismissReport('kp-post-1'));
      await tester.ensureVisible(dismiss);
      await tester.tap(dismiss);
      await tester.pumpAndSettle();
      expect(find.descendant(of: queue, matching: find.text(_reportTitle)), findsNothing);

      await tester.ensureVisible(find.byKey(DemoKeys.roleMember));
      await tester.tap(find.byKey(DemoKeys.roleMember));
      await tester.pumpAndSettle();
      final reportAgain = find.byKey(RefugeSafetyPreviewKeys.reportPost('kp-post-1'));
      await tester.ensureVisible(reportAgain);
      await tester.tap(reportAgain);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(DemoKeys.roleOrganizer));
      await tester.tap(find.byKey(DemoKeys.roleOrganizer));
      await tester.pumpAndSettle();

      final hide = find.byKey(RefugeSafetyPreviewKeys.hideReported('kp-post-1'));
      await tester.ensureVisible(hide);
      await tester.tap(hide);
      await tester.pumpAndSettle();
      expect(find.text(_reportTitle), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Starlight role chips keep WCAG AA contrast in Member and Organizer views', (
      tester,
    ) async {
      Future<void> pumpBanner(DemoPreviewRole role) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: KpopStarlightBanner(
                roleLabel: role == .organizer ? 'Organizer' : 'Member',
                child: DemoRoleSwitch(role: role, onChanged: (_) {}),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      void expectRoleChipContrast(Key key) {
        final chip = tester.widget<ChoiceChip>(find.byKey(key));
        final foreground = chip.labelStyle?.color;
        final background = chip.selected ? chip.selectedColor : chip.backgroundColor;
        expect(foreground, isNotNull);
        expect(background, isNotNull);
        expect(_contrastRatio(foreground!, background!), greaterThanOrEqualTo(4.5));
        final label = find.descendant(of: find.byKey(key), matching: find.byType(Text));
        final rendered = DefaultTextStyle.of(tester.element(label)).style.color;
        expect(rendered, isNotNull);
        expect(_contrastRatio(rendered!, background), greaterThanOrEqualTo(4.5));
      }

      for (final role in DemoPreviewRole.values) {
        await pumpBanner(role);
        expect(find.byType(KpopStarlightBanner), findsOneWidget);
        expectRoleChipContrast(DemoKeys.roleMember);
        expectRoleChipContrast(DemoKeys.roleOrganizer);
        expect(tester.takeException(), isNull);
      }
    });
  });
}
