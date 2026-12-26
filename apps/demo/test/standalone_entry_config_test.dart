import 'package:demo/src/demo_entry_widgets.dart';
import 'package:demo/src/demo_keys.dart';
import 'package:demo/src/demo_presets.dart';
import 'package:demo/src/demo_shell.dart';
import 'package:demo/src/standalone_entry_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('StandaloneEntryConfig host and dart-define resolution (Part of #212)', () {
    test('generic host prefix match forces kpop-club standalone mode', () {
      final config = StandaloneEntryConfig.resolve(
        host: 'kpopdemo.example.com',
        standalonePreset: '',
        hostPrefix: 'kpopdemo',
        isWeb: true,
      );

      expect(config.standaloneMode, isTrue);
      expect(config.preset, DemoPreset.kpopClub);
    });

    test('host prefix matching is case-insensitive', () {
      final config = StandaloneEntryConfig.resolve(
        host: 'KPopDemo.Example.COM',
        standalonePreset: '',
        hostPrefix: 'kpopdemo',
        isWeb: true,
      );

      expect(config.standaloneMode, isTrue);
      expect(config.preset, DemoPreset.kpopClub);
    });

    test('DEMO_STANDALONE_PRESET override forces standalone mode on any host', () {
      final config = StandaloneEntryConfig.resolve(
        host: 'demo.example.com',
        standalonePreset: 'kpop-club',
        hostPrefix: 'kpopdemo',
        isWeb: true,
      );

      expect(config.standaloneMode, isTrue);
      expect(config.preset, DemoPreset.kpopClub);
    });

    test('unknown DEMO_STANDALONE_PRESET falls back to kpop-club, not maker', () {
      final config = StandaloneEntryConfig.resolve(
        host: 'demo.example.com',
        standalonePreset: 'not-a-preset',
        hostPrefix: 'kpopdemo',
        isWeb: true,
      );

      expect(config.standaloneMode, isTrue);
      expect(config.preset, DemoPreset.kpopClub);
    });

    test('non-matching hosts keep standard query-param preset behavior', () {
      final config = StandaloneEntryConfig.resolve(
        uri: .parse('https://demo.example.com/?preset=kpop-club'),
        standalonePreset: '',
        hostPrefix: 'kpopdemo',
        isWeb: true,
      );

      expect(config.standaloneMode, isFalse);
      expect(config.preset, isNull);
      expect(
        DemoPreset.fromUri(.parse('https://demo.example.com/?preset=kpop-club')),
        DemoPreset.kpopClub,
      );
      expect(DemoPreset.fromUri(.parse('https://demo.example.com/')), DemoPreset.maker);
    });

    test('passed host still matches off-web so the resolver stays testable', () {
      final config = StandaloneEntryConfig.resolve(
        host: 'kpopdemo.example.com',
        standalonePreset: '',
        hostPrefix: 'kpopdemo',
        isWeb: false,
      );

      expect(config.standaloneMode, isTrue);
      expect(config.preset, DemoPreset.kpopClub);
    });

    test('non-web runs without a host or dart-define stay in standard mode', () {
      final config = StandaloneEntryConfig.resolve(
        standalonePreset: '',
        hostPrefix: 'kpopdemo',
        isWeb: false,
      );

      expect(config.standaloneMode, isFalse);
      expect(config.preset, isNull);
    });
  });

  group('Standalone K-pop shell chrome (Part of #212)', () {
    testWidgets(
      'standalone mode opens the K-pop experience with no preset picker or debug chrome',
      (tester) async {
        tester.view.physicalSize = const .new(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          DemoApp(
            store: .memory(),
            initialUri: .parse('https://kpopdemo.example.com/demo/kpop-club'),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Starlight Listening Club'), findsWidgets);
        expect(find.text('Friday Comeback Listening Party'), findsOneWidget);
        expect(find.byKey(DemoKeys.presetChip('kpop-club')), findsNothing);
        expect(find.byKey(DemoKeys.presetChip('maker')), findsNothing);
        expect(find.text('Preset preview'), findsNothing);
        expect(find.text('Offline preview'), findsNothing);
        expect(find.byKey(DemoKeys.sampleDataBanner), findsNothing);
        expect(find.byKey(DemoKeys.pilotCta), findsNothing);
        expect(find.text('Home'), findsOneWidget);
        expect(find.text('Feed'), findsOneWidget);
        expect(find.text('Profile'), findsOneWidget);

        final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
        expect(app.debugShowCheckedModeBanner, isFalse);
      },
    );

    testWidgets('standard mode still shows the preset picker on non-matching hosts', (
      tester,
    ) async {
      await tester.pumpWidget(
        DemoApp(store: .memory(), initialUri: .parse('https://demo.example.com/')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Northstar Maker Collective'), findsWidgets);
      expect(find.byKey(DemoKeys.presetChip('maker')), findsOneWidget);
      expect(find.byKey(DemoKeys.presetChip('kpop-club')), findsOneWidget);
      expect(find.byKey(DemoKeys.pilotCta), findsOneWidget);
    });

    testWidgets(
      'query-param kpop-club on a standard host redirects to Demo Mode without a preset picker',
      (tester) async {
        await tester.pumpWidget(
          DemoApp(
            store: .memory(),
            initialUri: .parse('https://demo.example.com/?preset=kpop-club'),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Starlight Listening Club'), findsWidgets);
        expect(find.byKey(DemoKeys.presetChip('kpop-club')), findsNothing);
        expect(find.text('Preset preview'), findsNothing);
        expect(find.byKey(DemoEntryKeys.demoBanner), findsOneWidget);
      },
    );
  });
}
