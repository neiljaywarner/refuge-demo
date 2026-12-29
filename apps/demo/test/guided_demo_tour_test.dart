import 'package:demo/src/demo_keys.dart';
import 'package:demo/src/demo_shell.dart';
import 'package:demo/src/guided_demo_tour_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('tour expands, steps forward and back, and finishes on Done', (tester) async {
    await tester.pumpWidget(DemoApp(store: .memory(), initialPreset: .kpopClub));
    await tester.pumpAndSettle();

    expect(find.byKey(DemoKeys.tourTrigger), findsOneWidget);
    expect(find.byKey(DemoKeys.tourCard), findsNothing);

    await tester.ensureVisible(find.byKey(DemoKeys.tourTrigger));
    await tester.tap(find.byKey(DemoKeys.tourTrigger));
    await tester.pumpAndSettle();

    expect(find.byKey(DemoKeys.tourCard), findsOneWidget);
    expect(find.text('Quick tour · Step 1 of 3'), findsOneWidget);
    expect(find.text('Organized Spaces & Weekly Rhythm'), findsOneWidget);

    await tester.ensureVisible(find.byKey(DemoKeys.tourNext));
    await tester.tap(find.byKey(DemoKeys.tourNext));
    await tester.pumpAndSettle();
    expect(find.text('Quick tour · Step 2 of 3'), findsOneWidget);
    expect(find.text('Invite-Only Entry & Roles'), findsOneWidget);

    await tester.ensureVisible(find.byKey(DemoKeys.tourNext));
    await tester.tap(find.byKey(DemoKeys.tourNext));
    await tester.pumpAndSettle();
    expect(find.text('Quick tour · Step 3 of 3'), findsOneWidget);
    expect(find.text('Family Safety & Moderation'), findsOneWidget);

    await tester.ensureVisible(find.byKey(DemoKeys.tourBack));
    await tester.tap(find.byKey(DemoKeys.tourBack));
    await tester.pumpAndSettle();
    expect(find.text('Quick tour · Step 2 of 3'), findsOneWidget);

    await tester.ensureVisible(find.byKey(DemoKeys.tourNext));
    await tester.tap(find.byKey(DemoKeys.tourNext));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(DemoKeys.tourDone));
    await tester.tap(find.byKey(DemoKeys.tourDone));
    await tester.pumpAndSettle();

    expect(find.byKey(DemoKeys.tourCard), findsNothing);
    expect(find.byKey(DemoKeys.tourTrigger), findsNothing);
  });

  testWidgets('Step 2 role chips switch between Organizer, Parent / Safety, and Member', (
    tester,
  ) async {
    await tester.pumpWidget(DemoApp(store: .memory(), initialPreset: .kpopClub));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(DemoKeys.tourTrigger));
    await tester.tap(find.byKey(DemoKeys.tourTrigger));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(DemoKeys.tourNext));
    await tester.tap(find.byKey(DemoKeys.tourNext));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(DemoKeys.tourRoleOrganizer));
    await tester.tap(find.byKey(DemoKeys.tourRoleOrganizer));
    await tester.pumpAndSettle();
    expect(find.text('Pause space'), findsOneWidget);

    await tester.ensureVisible(find.byKey(DemoKeys.tourRoleParentSafety));
    await tester.tap(find.byKey(DemoKeys.tourRoleParentSafety));
    await tester.pumpAndSettle();
    expect(find.text('Pause space'), findsNothing);
    expect(find.textContaining('Parent / Safety view:'), findsOneWidget);

    await tester.ensureVisible(find.byKey(DemoKeys.tourRoleMember));
    await tester.tap(find.byKey(DemoKeys.tourRoleMember));
    await tester.pumpAndSettle();
    expect(find.text('Pause space'), findsNothing);
    expect(find.textContaining('Parent / Safety view:'), findsNothing);
  });

  testWidgets('1-tap dismiss hides the tour from collapsed and expanded states', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: GuidedDemoTourCard(isOrganizer: false, onSetOrganizer: (_) {})),
      ),
    );
    await tester.tap(find.byKey(DemoKeys.tourDismiss));
    await tester.pumpAndSettle();
    expect(find.byKey(DemoKeys.tourTrigger), findsNothing);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GuidedDemoTourCard(
            key: const ValueKey<String>('expanded-tour'),
            isOrganizer: false,
            onSetOrganizer: (_) {},
            initiallyExpanded: true,
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(DemoKeys.tourDismiss));
    await tester.pumpAndSettle();
    expect(find.byKey(DemoKeys.tourCard), findsNothing);
  });

  testWidgets('expanded steps fit 375px at 2.0x text scale without overflow', (tester) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(size: Size(375, 812), textScaler: .linear(2.0)),
          child: Scaffold(
            body: SingleChildScrollView(
              padding: const .all(12),
              child: GuidedDemoTourCard(
                isOrganizer: false,
                onSetOrganizer: (_) {},
                initiallyExpanded: true,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.byKey(DemoKeys.tourNext));
    await tester.tap(find.byKey(DemoKeys.tourNext));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.byKey(DemoKeys.tourNext));
    await tester.tap(find.byKey(DemoKeys.tourNext));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
