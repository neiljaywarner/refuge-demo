import 'dart:ui' show Tristate;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:refuge_core/refuge_core.dart';
import 'package:refuge_ui/refuge_ui.dart';

void main() {
  const studyConfig = WeeklyRhythmConfig(
    provenanceId: 'system:study-rhythm',
    kind: .studyEpisode,
    title: 'Week 4: Listening First',
    summary: 'Read the short guide, then join Thursday evening for a calm table.',
    weekday: DateTime.thursday,
    hourUtc: 19,
    minuteUtc: 0,
    ctaLabel: 'RSVP Going',
    callRoomId: 'weekly-table-room',
    links: [
      .new(label: 'Reading Guide', url: 'https://example.org/guide'),
      .new(label: 'Audio Intro', url: 'https://example.org/audio'),
    ],
  );

  testWidgets('study episode renders links, next session, RSVP and Join Call on 1280px', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const .new(1280, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    var rsvpTapped = false;
    var callTapped = false;
    RhythmLink? openedLink;

    await tester.pumpWidget(
      MaterialApp(
        theme: SensoryThemeData.getTheme(.sage),
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const .all(24),
            child: RhythmHeroCard(
              config: studyConfig,
              now: .utc(2026, 12, 22, 12),
              onPrimaryAction: () => rsvpTapped = true,
              onJoinCall: () => callTapped = true,
              onOpenLink: (link) => openedLink = link,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Week 4: Listening First'), findsOneWidget);
    expect(find.text('Study Episode'), findsOneWidget);
    expect(find.text('Next: Thu · 19:00 UTC'), findsOneWidget);
    expect(find.text('Reading Guide'), findsOneWidget);
    expect(find.text('Audio Intro'), findsOneWidget);
    expect(find.byKey(RhythmHeroCardKeys.linkChip(0, 'Reading Guide')), findsOneWidget);
    expect(find.byKey(RhythmHeroCardKeys.linkChip(1, 'Audio Intro')), findsOneWidget);
    expect(find.byKey(RhythmHeroCardKeys.primaryAction), findsOneWidget);
    expect(find.byKey(RhythmHeroCardKeys.joinCall), findsOneWidget);

    final semanticsWidgets = tester
        .widgetList<Semantics>(
          find.descendant(of: find.byType(RhythmHeroCard), matching: find.byType(Semantics)),
        )
        .toList();
    expect(
      semanticsWidgets.first.properties.label,
      'Study Episode: Week 4: Listening First. Next: Thu · 19:00 UTC.',
    );
    final identifiers = {for (final s in semanticsWidgets) ?s.properties.identifier};
    expect(
      identifiers,
      containsAll([
        RhythmHeroCardKeys.linkChipId(0, 'Reading Guide'),
        RhythmHeroCardKeys.linkChipId(1, 'Audio Intro'),
        RhythmHeroCardKeys.primaryActionId,
        RhythmHeroCardKeys.joinCallId,
      ]),
    );

    await tester.tap(find.byKey(RhythmHeroCardKeys.linkChip(0, 'Reading Guide')));
    await tester.tap(find.byKey(RhythmHeroCardKeys.primaryAction));
    await tester.tap(find.byKey(RhythmHeroCardKeys.joinCall));
    expect(openedLink?.label, 'Reading Guide');
    expect(rsvpTapped, isTrue);
    expect(callTapped, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('duplicate resource link labels keep distinct sibling keys and identifiers (#165)', (
    tester,
  ) async {
    const duplicateLinksConfig = WeeklyRhythmConfig(
      provenanceId: 'system:dup-links',
      kind: .studyEpisode,
      title: 'Session Notes',
      summary: 'Two links sharing the same label.',
      weekday: DateTime.thursday,
      hourUtc: 19,
      minuteUtc: 0,
      ctaLabel: 'RSVP Going',
      links: [
        .new(label: 'Notes', url: 'https://example.org/part-1'),
        .new(label: 'Notes', url: 'https://example.org/part-2'),
      ],
    );
    RhythmLink? opened;

    await tester.pumpWidget(
      MaterialApp(
        theme: SensoryThemeData.getTheme(.sage),
        home: Scaffold(
          body: RhythmHeroCard(
            config: duplicateLinksConfig,
            now: .utc(2026, 12, 22, 12),
            onOpenLink: (link) => opened = link,
          ),
        ),
      ),
    );

    expect(find.byKey(RhythmHeroCardKeys.linkChip(0, 'Notes')), findsOneWidget);
    expect(find.byKey(RhythmHeroCardKeys.linkChip(1, 'Notes')), findsOneWidget);
    await tester.tap(find.byKey(RhythmHeroCardKeys.linkChip(1, 'Notes')));
    expect(opened?.url, 'https://example.org/part-2');
    expect(tester.takeException(), isNull);
  });

  testWidgets('running-club pace RSVP selects pace group and confirms Going at 360px (#166)', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const .new(360, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    const paceConfig = WeeklyRhythmConfig(
      provenanceId: 'system:run-club-rhythm',
      kind: .paceSchedule,
      title: 'Saturday Lakeside Group Run',
      summary: 'Pick a pace group and tap RSVP so the pace leader knows who is joining.',
      weekday: DateTime.saturday,
      hourUtc: 13,
      minuteUtc: 0,
      ctaLabel: 'RSVP Going',
    );
    var selectedPaceId = 'easy';
    var going = false;

    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) => MaterialApp(
          theme: SensoryThemeData.getTheme(.sage),
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const .all(12),
              child: RhythmHeroCard(
                config: paceConfig,
                now: .utc(2026, 12, 24, 12),
                rsvpConfirmed: going,
                slotOptions: [
                  .new(id: 'easy', label: 'Easy 11:00/mi', selected: selectedPaceId == 'easy'),
                  .new(id: 'steady', label: 'Steady 9:30/mi', selected: selectedPaceId == 'steady'),
                  .new(id: 'fast', label: 'Fast 8:00/mi', selected: selectedPaceId == 'fast'),
                ],
                onSelectSlot: (slot) => setState(() => selectedPaceId = slot.id),
                onPrimaryAction: () => setState(() => going = !going),
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Pace Groups'), findsOneWidget);
    expect(find.text('Saturday Lakeside Group Run'), findsOneWidget);
    expect(find.text('Next: Sat · 13:00 UTC'), findsOneWidget);
    expect(find.text('Easy 11:00/mi'), findsOneWidget);
    expect(find.text('Steady 9:30/mi'), findsOneWidget);
    expect(find.text('Fast 8:00/mi'), findsOneWidget);
    expect(find.byKey(RhythmHeroCardKeys.slotChip('easy')), findsOneWidget);
    expect(find.byKey(RhythmHeroCardKeys.slotChip('steady')), findsOneWidget);
    expect(find.byKey(RhythmHeroCardKeys.slotChip('fast')), findsOneWidget);
    expect(find.byKey(RhythmHeroCardKeys.primaryAction), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(RhythmHeroCardKeys.slotChip('steady')));
    await tester.pump();
    expect(selectedPaceId, 'steady');

    await tester.tap(find.byKey(RhythmHeroCardKeys.primaryAction));
    await tester.pump();
    expect(going, isTrue);
    expect(find.text('Going'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('capped tee-sheet slots work on 360px mobile at 2.0x text scale with zero overflow', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const .new(360, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    const teeConfig = WeeklyRhythmConfig(
      provenanceId: 'system:tee-rhythm',
      kind: .teeSheet,
      title: 'Saturday Morning Tee Sheet',
      summary: 'Pick an open foursome slot below.',
      weekday: DateTime.saturday,
      hourUtc: 14,
      minuteUtc: 30,
      ctaLabel: 'Confirm Tee Time',
    );
    RhythmSlotOption? picked;

    await tester.pumpWidget(
      MaterialApp(
        theme: SensoryThemeData.getTheme(.clean),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: const .linear(2)),
          child: child!,
        ),
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const .all(12),
            child: RhythmHeroCard(
              config: teeConfig,
              now: .utc(2026, 12, 24, 12),
              slotOptions: const [
                .new(id: 's1', label: '08:30', spotsRemaining: 2),
                .new(id: 's2', label: '09:00', spotsRemaining: 0),
              ],
              onSelectSlot: (slot) => picked = slot,
            ),
          ),
        ),
      ),
    );

    expect(find.text('08:30 · 2 left'), findsOneWidget);
    expect(find.text('09:00 · Full'), findsOneWidget);

    await tester.tap(find.byKey(RhythmHeroCardKeys.slotChip('s2')));
    expect(picked, isNull);

    await tester.tap(find.byKey(RhythmHeroCardKeys.slotChip('s1')));
    expect(picked?.id, 's1');
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'full slot exposes disabled semantics and tooltip, RSVP exposes selected state and 40dp height',
    (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        const teeConfig = WeeklyRhythmConfig(
          provenanceId: 'system:tee-a11y',
          kind: .teeSheet,
          title: 'Saturday Morning Tee Sheet',
          summary: 'Pick an open foursome slot below.',
          weekday: DateTime.saturday,
          hourUtc: 14,
          minuteUtc: 30,
          ctaLabel: 'Confirm Tee Time',
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: SensoryThemeData.getTheme(.clean),
            home: Scaffold(
              body: RhythmHeroCard(
                config: teeConfig,
                now: .utc(2026, 12, 24, 12),
                rsvpConfirmed: true,
                slotOptions: const [
                  .new(id: 'open', label: '08:30', spotsRemaining: 2),
                  .new(id: 'full', label: '09:00', spotsRemaining: 0),
                ],
                onSelectSlot: (_) {},
                onPrimaryAction: () {},
              ),
            ),
          ),
        );

        expect(find.byTooltip('Slot is full'), findsOneWidget);
        final fullSemantics = tester.getSemantics(
          find.bySemanticsIdentifier(RhythmHeroCardKeys.slotChipId('full')),
        );
        expect(fullSemantics.flagsCollection.isEnabled, Tristate.isFalse);

        final rsvpFinder = find.byKey(RhythmHeroCardKeys.primaryAction);
        expect(tester.getSize(rsvpFinder).height, greaterThanOrEqualTo(40));
        final rsvpSemantics = tester.getSemantics(
          find.bySemanticsIdentifier(RhythmHeroCardKeys.primaryActionId),
        );
        expect(rsvpSemantics.flagsCollection.isButton, isTrue);
        expect(rsvpSemantics.flagsCollection.isSelected, Tristate.isTrue);
      } finally {
        semantics.dispose();
      }
    },
  );

  testWidgets('matches mobile sage and desktop dark goldens', (tester) async {
    tester.view
      ..physicalSize = const .new(390, 560)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: SensoryThemeData.getTheme(.sage),
        home: Scaffold(
          body: Padding(
            padding: const .all(16),
            child: RhythmHeroCard(
              config: studyConfig,
              now: .utc(2026, 12, 22, 12),
              onPrimaryAction: () {},
              onJoinCall: () {},
              onOpenLink: (_) {},
            ),
          ),
        ),
      ),
    );

    await expectLater(
      find.byType(RhythmHeroCard),
      matchesGoldenFile('goldens/rhythm_hero_card_mobile_sage.png'),
    );

    tester.view
      ..physicalSize = const .new(1280, 520)
      ..devicePixelRatio = 1;
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: SensoryThemeData.getTheme(.charcoal),
        home: Scaffold(
          body: Padding(
            padding: const .all(24),
            child: RhythmHeroCard(
              config: studyConfig,
              now: .utc(2026, 12, 22, 12),
              rsvpConfirmed: true,
              onPrimaryAction: () {},
              onJoinCall: () {},
              onOpenLink: (_) {},
            ),
          ),
        ),
      ),
    );

    await expectLater(
      find.byType(RhythmHeroCard),
      matchesGoldenFile('goldens/rhythm_hero_card_desktop_dark.png'),
    );
  });

  test('formatSessionLocal renders 12-hour AM/PM times, tz suffix, and day rollover', () {
    expect(
      RhythmHeroCard.formatSessionLocal(
        DateTime.utc(2026, 12, 24, 6),
        utcOffset: const Duration(hours: -6),
        timeZoneLabel: 'CT',
      ),
      'Next: Thu · 12:00 AM CT',
    );
    expect(
      RhythmHeroCard.formatSessionLocal(
        DateTime.utc(2026, 12, 24, 18),
        utcOffset: const Duration(hours: -6),
        timeZoneLabel: 'CT',
      ),
      'Next: Thu · 12:00 PM CT',
    );
    expect(
      RhythmHeroCard.formatSessionLocal(
        DateTime.utc(2026, 12, 24, 19, 30),
        utcOffset: const Duration(hours: -6),
        timeZoneLabel: 'CT',
      ),
      'Next: Thu · 1:30 PM CT',
    );
    expect(
      RhythmHeroCard.formatSessionLocal(
        DateTime.utc(2026, 12, 25, 2),
        utcOffset: const Duration(hours: -6),
      ),
      'Next: Thu · 8:00 PM',
    );
  });

  testWidgets('useLocalTime displays 12-hour AM/PM schedule without raw UTC', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: SensoryThemeData.getTheme(.sage),
        home: Scaffold(
          body: RhythmHeroCard(
            config: studyConfig,
            now: .utc(2026, 12, 22, 12),
            useLocalTime: true,
          ),
        ),
      ),
    );

    expect(find.textContaining('UTC'), findsNothing);
    expect(find.textContaining(RegExp(r'Next: \w{3} · \d{1,2}:\d{2} (AM|PM)')), findsOneWidget);
  });
}
