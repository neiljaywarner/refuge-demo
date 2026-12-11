// Match the package's Flutter SDK import on older Flutter releases.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:refuge_ui/refuge_ui.dart';

void main() {
  group('SensoryThemeData & SensoryMode', () {
    test('cycles through all four sensory modes cleanly', () {
      var mode = SensoryMode.clean;
      mode = mode.nextMode();
      expect(mode, equals(SensoryMode.sage));
      mode = mode.nextMode();
      expect(mode, equals(SensoryMode.charcoal));
      mode = mode.nextMode();
      expect(mode, equals(SensoryMode.contrast));
      mode = mode.nextMode();
      expect(mode, equals(SensoryMode.clean));
      expect(SensoryMode.fromName('unknown'), equals(SensoryMode.sage));
      expect(SensoryMode.fromName('charcoal'), equals(SensoryMode.charcoal));
    });

    test('builds light and dark Material 3 themes without errors', () {
      for (final mode in SensoryMode.values) {
        final theme = SensoryThemeData.getTheme(mode);
        expect(theme.useMaterial3, isTrue);
      }
      expect(SensoryThemeData.getTheme(SensoryMode.charcoal).brightness, equals(Brightness.dark));
      expect(SensoryThemeData.getTheme(SensoryMode.sage).brightness, equals(Brightness.light));
    });
  });

  group('Shared UI chrome widgets', () {
    testWidgets('LiveSyncStatusChip renders live, syncing, and offline states cleanly', (
      tester,
    ) async {
      var tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: SensoryThemeData.getTheme(.sage),
          home: Scaffold(
            body: Column(
              children: [
                LiveSyncStatusChip(state: .live, onTap: () => tapped = true),
                const LiveSyncStatusChip(state: .syncing, pendingCount: 2),
                const LiveSyncStatusChip(state: .offline, pendingCount: 3),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Live · Synced'), findsOneWidget);
      expect(find.text('Syncing (2)...'), findsOneWidget);
      expect(find.text('Offline · 3 queued'), findsOneWidget);

      await tester.tap(find.text('Live · Synced'));
      expect(tapped, isTrue);
    });

    testWidgets('SanctuarySpaceHeader and EmptyStateCard fit narrow 360px viewport', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      var retried = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: SensoryThemeData.getTheme(.charcoal),
          home: Scaffold(
            body: ListView(
              children: [
                const SanctuarySpaceHeader(
                  title: 'General Sanctuary',
                  subtitle: 'Calm daily reflections and gentle check-ins.',
                  trailing: LiveSyncStatusChip(state: .live),
                ),
                EmptyStateCard(
                  icon: Icons.cloud_off_outlined,
                  title: 'Nothing queued yet',
                  message: 'Write a calm reflection to test local SQLite sync.',
                  actionLabel: 'Retry sync',
                  onAction: () => retried = true,
                ),
              ],
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('General Sanctuary'), findsOneWidget);
      await tester.tap(find.text('Retry sync'));
      expect(retried, isTrue);
    });

    testWidgets('LiveConnectionChip renders live, connecting, and retrying with 360px safety', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      var retried = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: SensoryThemeData.getTheme(.clean),
          home: Scaffold(
            body: Column(
              crossAxisAlignment: .start,
              children: [
                const LiveConnectionChip(
                  isLive: false,
                  isRetrying: false,
                  label: 'Connecting to shared server…',
                ),
                const LiveConnectionChip(
                  isLive: true,
                  isRetrying: false,
                  label: 'Live: shared with everyone',
                ),
                LiveConnectionChip(
                  isLive: false,
                  isRetrying: true,
                  label: "Can't reach the server, retrying",
                  detail: 'Last loaded 12:34:56',
                  onRetry: () => retried += 1,
                ),
              ],
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('Connecting to shared server…'), findsOneWidget);
      expect(find.text('Live: shared with everyone'), findsOneWidget);
      expect(find.text("Can't reach the server, retrying"), findsOneWidget);
      expect(find.text('Last loaded 12:34:56'), findsOneWidget);
      await tester.tap(find.text('Retry'));
      expect(retried, 1);
    });
  });
}
