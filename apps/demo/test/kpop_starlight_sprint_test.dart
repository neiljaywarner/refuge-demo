import 'package:demo/src/demo_keys.dart';
import 'package:demo/src/demo_moderation_preview.dart';
import 'package:demo/src/demo_presets.dart';
import 'package:demo/src/demo_shell.dart';
import 'package:demo/src/kpop_club_preset_extras.dart';
import 'package:demo/src/music_club_listening_party.dart';
import 'package:demo/src/refuge_preteen_safety_preview.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:refuge_ui/refuge_ui.dart';

const _spoilerTitle = 'Spoiler: chorus harmony stack after the second verse';
const _spoilerBody =
    'Tagged so late listeners can hide this until they finish the first playthrough.';
const _spoilerAuthorLine = 'Eli Cho · @eli_stems';
const _reportTitle = 'Friday comeback countdown: pick your listening wave above';

const _weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
const _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

String _localClock(DateTime utc) {
  final local = utc.toLocal();
  final hour12 = local.hour % 12 == 0 ? 12 : local.hour % 12;
  final minute = local.minute.toString().padLeft(2, '0');
  return '$hour12:$minute ${local.hour >= 12 ? 'PM' : 'AM'}';
}

String _localWeekday(DateTime utc) => _weekdays[utc.toLocal().weekday - 1];

String _gatheringStart(DateTime utc) {
  final local = utc.toLocal();
  return '${_localWeekday(utc)}, ${_months[local.month - 1]} ${local.day} at ${_localClock(utc)} '
      '${formatKpopLocalTimeZone(utc)}';
}

Future<void> _pumpKpop(WidgetTester tester, {Size size = const Size(390, 844)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(DemoApp(store: DemoLocalStore.memory(), initialPreset: .kpopClub));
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

void _expectNoKpopTimerJargon() {
  expect(find.textContaining('UTC'), findsNothing);
  expect(find.textContaining('2d 4h 30m'), findsNothing);
  expect(find.textContaining('T23:00:00'), findsNothing);
  expect(find.textContaining('.000Z'), findsNothing);
}

void main() {
  group('K-pop Starlight sprint (Part of #212)', () {
    testWidgets('mood chips on OrganizerSpotlightCard update selection cleanly', (tester) async {
      await _pumpKpop(tester);

      final cozy = find.byKey(OrganizerSpotlightKeys.moodChip('cozy'));
      await tester.ensureVisible(cozy);
      expect(tester.widget<FilterChip>(cozy).selected, isFalse);
      expect(find.text('How are you feeling about the comeback?'), findsOneWidget);
      expect(find.text('Cozy · 6 fans'), findsOneWidget);

      await tester.tap(cozy);
      await tester.pumpAndSettle();

      expect(tester.widget<FilterChip>(cozy).selected, isTrue);
      expect(find.text('Cozy · 7 fans'), findsOneWidget);
      expect(tester.widget<FilterChip>(cozy).onSelected, isNotNull);

      await tester.tap(cozy);
      await tester.pumpAndSettle();
      expect(tester.widget<FilterChip>(cozy).selected, isFalse);
      expect(find.text('Cozy · 6 fans'), findsOneWidget);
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
      expect(find.text('Invite-only'), findsOneWidget);
      expect(find.byKey(KpopClubPresetKeys.rolePill), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(KpopClubPresetKeys.starlightBanner),
          matching: find.text('Starlight Listening Club'),
        ),
        findsNothing,
      );
      expect(find.text('Starlight Listening Club'), findsWidgets);
      expect(
        find.text('A calm, invite-only space for weekly comeback listening parties.'),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(KpopClubPresetKeys.starlightBanner),
          matching: find.byKey(DemoKeys.roleSwitch),
        ),
        findsNothing,
      );

      final sample = tester.widget<Text>(find.byKey(DemoKeys.sampleDataBanner));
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

      expect(find.text('Demo preview'), findsWidgets);
      expect(find.textContaining('Preview as:'), findsOneWidget);
      await tester.ensureVisible(find.byKey(DemoKeys.roleSwitch));
      expectRoleChipContrast(DemoKeys.roleMember);
      expectRoleChipContrast(DemoKeys.roleOrganizer);

      await tester.ensureVisible(find.byKey(DemoKeys.roleOrganizer));
      await tester.tap(find.byKey(DemoKeys.roleOrganizer));
      await tester.pumpAndSettle();
      expect(find.textContaining('Preview as: Organizer'), findsOneWidget);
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
      expect(find.textContaining('Starts in'), findsWidgets);
      expect(find.textContaining('Comeback in'), findsNothing);
      _expectNoKpopTimerJargon();

      expect(find.byKey(KpopClubPresetKeys.hideSpoilersToggle), findsOneWidget);
      expect(find.text('Spoilers hidden'), findsOneWidget);
      expect(find.text('Spoiler posts stay blurred until you tap them.'), findsOneWidget);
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

    testWidgets('Hide Spoilers author-line tap keeps the spoiler guard until reveal', (
      tester,
    ) async {
      await _pumpKpop(tester);

      final toggle = find.byKey(KpopClubPresetKeys.hideSpoilersToggle);
      await tester.ensureVisible(toggle);
      if (find.text('Show spoilers').evaluate().isNotEmpty) {
        await tester.tap(toggle);
        await tester.pumpAndSettle();
      }
      expect(find.text('Spoilers hidden'), findsOneWidget);
      expect(find.text('Spoiler hidden · tap to reveal'), findsOneWidget);

      final author = find.text(_spoilerAuthorLine);
      await tester.ensureVisible(author);
      await tester.tap(author);
      await tester.pumpAndSettle();

      expect(find.text('Spoiler hidden · tap to reveal'), findsOneWidget);
      expect(find.byKey(KpopClubPresetKeys.spoilerBody('kp-post-spoiler')), findsOneWidget);

      final reveal = find.byKey(KpopClubPresetKeys.spoilerBody('kp-post-spoiler'));
      await tester.ensureVisible(reveal);
      await tester.tap(reveal);
      await tester.pumpAndSettle();

      expect(find.byKey(KpopClubPresetKeys.spoilerBody('kp-post-spoiler')), findsNothing);
      expect(find.text('Spoiler hidden · tap to reveal'), findsNothing);
      expect(find.text(_spoilerTitle), findsOneWidget);
      expect(find.text(_spoilerBody), findsOneWidget);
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
      expect(find.text('Add a note at any moment in a song.'), findsOneWidget);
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
      expect(find.text('Direct messages are approved by an organizer'), findsOneWidget);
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
      expect(find.descendant(of: queue, matching: find.text('Reported posts')), findsOneWidget);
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

  group('K-pop club UX simplification (Closes #239)', () {
    test('plain-English countdown drops d/h/m shorthand and hides minutes over an hour', () {
      final party = DateTime.utc(2026, 12, 25, 23);
      expect(
        formatKpopComebackCountdown(DateTime.utc(2026, 12, 23, 19), party),
        'Starts in 2 days, 4 hours',
      );
      expect(
        formatKpopComebackCountdown(DateTime.utc(2026, 12, 25, 22, 15), party),
        'Starts in 45 minutes',
      );
      expect(formatKpopComebackCountdown(party, party), 'Starting now');
      expect(
        formatKpopComebackCountdown(DateTime.utc(2026, 12, 23, 19), party),
        isNot(contains('d ')),
      );
    });

    test('countdown and listening party share the next Friday 23:00 UTC event', () {
      final frozen = DateTime.utc(2026, 12, 24, 18, 30);
      final party = kpopListeningPartyAt(frozen);
      expect(party, DateTime.utc(2026, 12, 25, 23));
      expect(party.weekday, DateTime.friday);
      expect(DemoPreset.kpopClub.buildSnapshot().calls.single.startsAt, kpopListeningPartyAt());
    });

    testWidgets('countdown chip defaults to the real clock and honors a test override', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: KpopComebackCountdownChip(now: null))),
      );
      await tester.pump();
      final live = tester.widget<Text>(
        find.descendant(
          of: find.byKey(KpopClubPresetKeys.countdownChip),
          matching: find.byType(Text),
        ),
      );
      expect(live.data, formatKpopComebackCountdown(DateTime.now(), kpopListeningPartyAt()));
      expect(live.data, isNot(contains('2d 4h')));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: KpopComebackCountdownChip(now: kKpopDemoNow)),
        ),
      );
      await tester.pump();
      expect(
        find.text(formatKpopComebackCountdown(kKpopDemoNow, kpopListeningPartyAt(kKpopDemoNow))),
        findsOneWidget,
      );
    });

    testWidgets('countdown chip uses the loaded gathering start instead of rolling on its own', (
      tester,
    ) async {
      final loadedStart = DateTime.utc(2026, 12, 25, 23);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: KpopComebackCountdownChip(
              now: DateTime.utc(2026, 12, 26, 1),
              comebackAt: loadedStart,
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Starting now'), findsOneWidget);
      expect(
        find.text(
          formatKpopComebackCountdown(DateTime.utc(2026, 12, 26, 1), kpopListeningPartyAt()),
        ),
        findsNothing,
      );
    });

    testWidgets('live countdown text refreshes and a now override stays frozen', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: KpopComebackCountdownChip(
              comebackAt: DateTime.now().toUtc().add(const Duration(minutes: 45, seconds: 20)),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.textContaining('Starts in'), findsOneWidget);
      await tester.pump(const Duration(minutes: 1));
      expect(find.byKey(KpopClubPresetKeys.countdownChip), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: KpopComebackCountdownChip(
              now: kKpopDemoNow,
              comebackAt: kKpopDemoNow.add(const Duration(minutes: 45)),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Starts in 45 minutes'), findsOneWidget);
      await tester.pump(const Duration(minutes: 1));
      expect(find.text('Starts in 45 minutes'), findsOneWidget);
    });

    testWidgets('listening party uses local time, headcounts, and choice confirmation', (
      tester,
    ) async {
      await _pumpKpop(tester);
      final party = kpopListeningPartyAt();
      final weekday = _localWeekday(party);
      final clock = _localClock(party);

      expect(find.text('Listening Party'), findsWidgets);
      expect(find.text('Watch Party'), findsNothing);
      expect(find.text('See the listening plan'), findsOneWidget);
      expect(find.text('Tracklist Notes'), findsNothing);
      expect(find.text('Which part will you join?'), findsOneWidget);
      expect(find.text('Pre-show chat · 142 going'), findsOneWidget);
      expect(find.text('Live countdown · 128 going'), findsOneWidget);
      expect(find.text('Spoiler-free recap · 96 going'), findsOneWidget);
      expect(find.text('Count me in'), findsOneWidget);
      expect(find.textContaining(weekday), findsWidgets);
      expect(find.textContaining(clock), findsWidgets);
      _expectNoKpopTimerJargon();

      final slot = find.text('Pre-show chat · 142 going');
      await tester.ensureVisible(slot);
      await tester.tap(slot);
      await tester.pumpAndSettle();
      expect(find.text("You're joining: Pre-show chat"), findsOneWidget);

      await tester.ensureVisible(find.text('Count me in'));
      await tester.tap(find.text('Count me in'));
      await tester.pumpAndSettle();
      expect(find.text("✓ You're going"), findsOneWidget);

      final notes = find.text('See the listening plan');
      await tester.ensureVisible(notes);
      await tester.tap(notes);
      await tester.pumpAndSettle();
      expect(find.textContaining('Pre-show chat (30 minutes before)'), findsOneWidget);
      expect(find.textContaining('At start time: live countdown'), findsOneWidget);
      expect(find.textContaining('UTC'), findsNothing);
    });

    testWidgets('gathering detail, profile, feed copy, and 390x844 layout stay readable', (
      tester,
    ) async {
      await _pumpKpop(tester);
      expect(find.text('Note from your organizer'), findsOneWidget);
      expect(
        find.textContaining('Fictional sample fan club saved locally in this browser.'),
        findsNothing,
      );
      _expectNoKpopTimerJargon();
      expect(tester.takeException(), isNull);

      final call = find.byKey(DemoKeys.callCard('kp-call-1'));
      await tester.ensureVisible(call);
      await tester.tap(call);
      await tester.pumpAndSettle();
      final startsAt = DemoPreset.kpopClub.buildSnapshot().calls.single.startsAt;
      expect(find.text(_gatheringStart(startsAt)), findsOneWidget);
      expect(find.textContaining('T23:00:00'), findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(find.text('Members'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('study, run, golf, and maker presets show local times and keep left-slot copy', (
      tester,
    ) async {
      Future<void> pumpPreset(String slug) async {
        await tester.pumpWidget(
          DemoApp(
            store: DemoLocalStore.memory(),
            initialUri: .parse('https://demo.refugesite.com/?preset=$slug'),
          ),
        );
        await tester.pumpAndSettle();
      }

      await pumpPreset('study-group');
      expect(find.textContaining('UTC'), findsNothing);
      expect(find.textContaining(RegExp(r'Next: \w{3} · \d{1,2}:\d{2} (AM|PM)')), findsOneWidget);
      expect(find.text('RSVP Going'), findsOneWidget);
      expect(find.text('Count me in'), findsNothing);

      await pumpPreset('run-club');
      expect(find.text('8:30 min/mi · 4 left'), findsOneWidget);
      expect(find.textContaining(' going'), findsNothing);

      await pumpPreset('golf-league');
      expect(find.text('08:00 · 2 left'), findsOneWidget);
      expect(find.textContaining(' going'), findsNothing);

      await tester.pumpWidget(DemoApp(store: DemoLocalStore.memory()));
      await tester.pumpAndSettle();
      expect(find.text('Northstar Maker Collective'), findsWidgets);
      expect(find.text('Listening Party'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}
