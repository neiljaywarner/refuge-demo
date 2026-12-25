// Keep the Flutter SDK import for compatibility with older Flutter releases.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:refuge_ui/refuge_ui.dart';

void main() {
  Widget wrap(Widget child) => MaterialApp(
    theme: ThemeData(colorScheme: .fromSeed(seedColor: const .new(0xFF6D28D9)), useMaterial3: true),
    home: Scaffold(body: SingleChildScrollView(child: child)),
  );

  testWidgets('hides edit note action for regular members and shows check-in chips', (
    tester,
  ) async {
    SpotlightMoodOption? picked;
    await tester.pumpWidget(
      wrap(
        OrganizerSpotlightCard(
          title: 'Friday Listening Note',
          hostName: 'Minji Seo',
          hostNote: 'Settle in with tea—zero spoilers in chat until track 3 wraps.',
          onEditNote: () {},
          moods: const [
            .new(id: 'cozy', label: 'Cozy', count: 5),
            .new(id: 'first-time', label: 'First time', count: 2, selected: true),
          ],
          onSelectMood: (mood) => picked = mood,
        ),
      ),
    );

    expect(find.byKey(OrganizerSpotlightKeys.card), findsOneWidget);
    expect(find.text('Pinned by host'), findsOneWidget);
    expect(find.text('From Minji Seo'), findsOneWidget);
    expect(find.byKey(OrganizerSpotlightKeys.editNote), findsNothing);

    await tester.tap(find.byKey(OrganizerSpotlightKeys.moodChip('cozy')));
    await tester.pumpAndSettle();
    expect(picked?.id, 'cozy');
    expect(tester.takeException(), isNull);
  });

  testWidgets('exposes edit note action and Maestro identifier for organizers', (tester) async {
    var editTapped = false;
    final semantics = tester.ensureSemantics();
    addTearDown(semantics.dispose);

    await tester.pumpWidget(
      wrap(
        OrganizerSpotlightCard(
          title: 'Friday Listening Note',
          hostName: 'Minji Seo',
          hostNote: 'Host note copy',
          isOrganizer: true,
          onEditNote: () => editTapped = true,
          moods: const [.new(id: 'cozy', label: 'Cozy', count: 3)],
        ),
      ),
    );

    final editButton = find.byKey(OrganizerSpotlightKeys.editNote);
    expect(editButton, findsOneWidget);
    await tester.tap(editButton);
    await tester.pumpAndSettle();
    expect(editTapped, isTrue);

    final semanticsWidgets = tester.widgetList<Semantics>(
      find.descendant(of: find.byType(OrganizerSpotlightCard), matching: find.byType(Semantics)),
    );
    final identifiers = {for (final s in semanticsWidgets) ?s.properties.identifier};
    expect(
      identifiers,
      containsAll([
        OrganizerSpotlightKeys.editNoteIdentifier,
        OrganizerSpotlightKeys.moodChipIdentifier('cozy'),
      ]),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('lays out cleanly on 360px mobile and 640x320 landscape at 2.0x text scale', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(() {
      tester.view.reset();
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });

    for (final size in const [Size(360, 800), Size(640, 320)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;

      await tester.pumpWidget(
        wrap(
          OrganizerSpotlightCard(
            title: 'Tonight Comeback Spotlight',
            hostName: 'Minji Seo',
            hostNote: 'Drop your favorite calm lyric or acoustic moment after the countdown.',
            isOrganizer: true,
            onEditNote: () {},
            moods: const [
              .new(id: 'cozy', label: 'Cozy', count: 8),
              .new(id: 'replay', label: 'On repeat', count: 4),
              .new(id: 'new', label: 'First listen', count: 3),
            ],
            onSelectMood: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });
}
