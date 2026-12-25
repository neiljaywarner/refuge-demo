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
    expect(find.text('RSVP Going'), findsOneWidget);
    expect(find.text('Join Call'), findsOneWidget);

    final semantics = tester.widget<Semantics>(
      find.descendant(of: find.byType(RhythmHeroCard), matching: find.byType(Semantics)).first,
    );
    expect(
      semantics.properties.label,
      'Study Episode: Week 4: Listening First. Next: Thu · 19:00 UTC.',
    );

    await tester.tap(find.text('Reading Guide'));
    await tester.tap(find.text('RSVP Going'));
    await tester.tap(find.text('Join Call'));
    expect(openedLink?.label, 'Reading Guide');
    expect(rsvpTapped, isTrue);
    expect(callTapped, isTrue);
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

    await tester.tap(find.text('09:00 · Full'));
    expect(picked, isNull);

    await tester.tap(find.text('08:30 · 2 left'));
    expect(picked?.id, 's1');
    expect(tester.takeException(), isNull);
  });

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
}
