import 'package:flutter/widgets.dart' show Size;
import 'package:flutter_test/flutter_test.dart';
import 'package:demo/src/demo_shell.dart';
import 'package:demo/src/demo_entry_widgets.dart';
import 'package:demo/src/demo_keys.dart';
import 'package:demo/src/refuge_preteen_safety_preview.dart';

void main() {
  setUp(() {
    // Note: view setup is handled inside each testWidgets as requested.
  });

  testWidgets('Navigating to specific demo paths shows the demo banner', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      DemoApp(store: .memory(), initialUri: Uri.parse('https://kpop.example.com/demo/kpop-club')),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(DemoEntryKeys.demoBanner), findsOneWidget);
    expect(find.text('Demo Mode | Previewing Organizer & Member Views'), findsOneWidget);
    expect(find.byKey(DemoEntryKeys.inviteGate), findsNothing);
    expect(find.byKey(DemoKeys.inviteOnlyBadge), findsNothing);
  });

  testWidgets('Alternative paths also trigger demo mode', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    // Test demomode path
    await tester.pumpWidget(
      DemoApp(store: .memory(), initialUri: Uri.parse('https://kpop.example.com/demomode')),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(DemoEntryKeys.demoBanner), findsOneWidget);

    // Test preset query param
    await tester.pumpWidget(
      DemoApp(
        store: .memory(),
        initialUri: Uri.parse('https://kpop.example.com/?preset=kpop-club'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(DemoEntryKeys.demoBanner), findsOneWidget);
  });

  testWidgets('Root URL shows the invite gate', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      DemoApp(store: .memory(), initialUri: Uri.parse('https://kpop.example.com/')),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(DemoEntryKeys.inviteGate), findsOneWidget);
    expect(find.text('Try Interactive Demo (No Login Needed)'), findsOneWidget);
    expect(find.byKey(DemoEntryKeys.demoBanner), findsNothing);
  });

  testWidgets('Toggling between demo mode and sign in', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      DemoApp(store: .memory(), initialUri: Uri.parse('https://kpop.example.com/')),
    );
    await tester.pumpAndSettle();

    // Tap Try Demo
    await tester.tap(find.byKey(DemoEntryKeys.tryDemoButton));
    await tester.pumpAndSettle();
    expect(find.byKey(DemoEntryKeys.demoBanner), findsOneWidget);

    // Tap Real Sign In
    await tester.tap(find.byKey(DemoEntryKeys.realSignInButton));
    await tester.pumpAndSettle();
    expect(find.byKey(DemoEntryKeys.inviteGate), findsOneWidget);
  });

  testWidgets('Demo mode content verification', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      DemoApp(store: .memory(), initialUri: Uri.parse('https://kpop.example.com/demo/kpop-club')),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('going'), findsAtLeastNWidgets(1));
    expect(find.textContaining('spots open'), findsNothing);
  });

  testWidgets('demo mode seeds a report that the organizer can blur, plus an audit log', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      DemoApp(store: .memory(), initialUri: .parse('https://kpop.example.com/demo/kpop-club')),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(DemoKeys.roleOrganizer));
    await tester.pumpAndSettle();
    expect(find.byKey(RefugeSafetyPreviewKeys.organizerQueue), findsOneWidget);
    expect(find.byKey(RefugeSafetyPreviewKeys.auditLog), findsOneWidget);
    final blur = find.text('Blur Spoiler');
    await tester.ensureVisible(blur);
    await tester.tap(blur);
    await tester.pumpAndSettle();
    expect(find.text('Blur Spoiler'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
