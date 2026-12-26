import 'package:demo/src/demo_keys.dart';
import 'package:demo/src/demo_presets.dart';
import 'package:demo/src/demo_shell.dart';
import 'package:demo/src/kpop_club_preset_extras.dart';
import 'package:demo/src/standalone_entry_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _kpopHostUri = 'https://kpopclub.example.com/';
const _desktop = Size(1280, 800);
const _phone = Size(390, 844);

void main() {
  group('K-pop host and default preset without query string (Closes #247)', () {
    test('hosts starting with kpop load kpop-club on a bare /', () {
      final config = StandaloneEntryConfig.resolve(
        uri: .parse(_kpopHostUri),
        standalonePreset: '',
        isWeb: true,
      );

      expect(StandaloneEntryConfig.defaultHostPrefix, 'kpop');
      expect(config.standaloneMode, isTrue);
      expect(config.preset, DemoPreset.kpopClub);
    });

    test('DEFAULT_PRESET dart-define forces kpop-club on a non-matching host', () {
      final config = StandaloneEntryConfig.resolve(
        host: 'demo.example.com',
        defaultPreset: 'kpop-club',
        standalonePreset: '',
        isWeb: true,
      );

      expect(config.standaloneMode, isTrue);
      expect(config.preset, DemoPreset.kpopClub);
    });

    testWidgets('bare K-pop host URL opens Starlight without a preset query', (tester) async {
      await tester.pumpWidget(DemoApp(store: .memory(), initialUri: .parse(_kpopHostUri)));
      await tester.pumpAndSettle();

      expect(find.text('Starlight Listening Club'), findsWidgets);
      expect(find.text('Friday Comeback Listening Party'), findsOneWidget);
      expect(find.byKey(DemoKeys.presetChip('kpop-club')), findsNothing);
    });

    testWidgets('explicit ?preset=maker overrides the K-pop host default', (tester) async {
      await tester.pumpWidget(
        DemoApp(store: .memory(), initialUri: .parse('https://kpopclub.example.com/?preset=maker')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Northstar Maker Collective'), findsWidgets);
      expect(find.text('Starlight Listening Club'), findsNothing);
    });
  });

  group('K-pop desktop width, timezone, organizer, and GIF polish (#247, #248)', () {
    test('schedule pill includes the viewer local timezone label', () {
      final session = DateTime.utc(2026, 12, 25, 23);
      final now = DateTime.utc(2026, 12, 24, 18, 30);
      final label = formatKpopSchedulePill(session, now);
      final zone = formatKpopLocalTimeZone(session);

      expect(label, contains('local time'));
      expect(zone, 'local time');
    });

    testWidgets('1280x800 Home, Feed, and Profile keep a centered max-width column', (
      tester,
    ) async {
      _setViewport(tester, _desktop);
      await tester.pumpWidget(
        DemoApp(store: .memory(), initialUri: .parse('https://demo.example.com/?preset=kpop-club')),
      );
      await tester.pumpAndSettle();

      _expectCenteredColumn(tester);

      await tester.tap(find.byKey(DemoKeys.feedTab));
      await tester.pumpAndSettle();
      _expectCenteredColumn(tester);

      await tester.tap(find.byKey(DemoKeys.profileTab));
      await tester.pumpAndSettle();
      _expectCenteredColumn(tester);
    });

    testWidgets('390x844 Home column still uses the phone width', (tester) async {
      _setViewport(tester, _phone);
      await tester.pumpWidget(
        DemoApp(store: .memory(), initialUri: .parse('https://demo.example.com/?preset=kpop-club')),
      );
      await tester.pumpAndSettle();

      final column = tester.getRect(find.byKey(DemoKeys.contentColumn));
      expect(column.width, greaterThan(360));
      expect(column.width, lessThanOrEqualTo(390));
    });

    testWidgets('Organizer preview banner is visible on Home and Feed', (tester) async {
      _setViewport(tester, _phone);
      await tester.pumpWidget(
        DemoApp(store: .memory(), initialUri: .parse('https://demo.example.com/?preset=kpop-club')),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(DemoKeys.organizerPreviewBanner), findsNothing);
      expect(find.text('Organizer preview'), findsNothing);

      await tester.ensureVisible(find.byKey(DemoKeys.roleOrganizer));
      await tester.tap(find.byKey(DemoKeys.roleOrganizer));
      await tester.pumpAndSettle();

      expect(find.byKey(DemoKeys.organizerPreviewBanner), findsOneWidget);
      expect(find.text('Organizer preview'), findsOneWidget);
      expect(find.text('Pause space'), findsOneWidget);

      await tester.tap(find.byKey(DemoKeys.feedTab));
      await tester.pumpAndSettle();
      expect(find.byKey(DemoKeys.organizerPreviewBanner), findsOneWidget);

      await tester.tap(find.byKey(DemoKeys.homeTab));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(DemoKeys.organizerPreviewBackToMember));
      await tester.tap(find.byKey(DemoKeys.organizerPreviewBackToMember));
      await tester.pumpAndSettle();

      expect(find.byKey(DemoKeys.organizerPreviewBanner), findsNothing);
      expect(find.text('Pause space'), findsNothing);
    });

    testWidgets('home schedule shows the local timezone label', (tester) async {
      await tester.pumpWidget(
        DemoApp(store: .memory(), initialUri: .parse('https://demo.example.com/?preset=kpop-club')),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('local time'), findsWidgets);
    });

    testWidgets('Listening Party GIF placeholder uses finished preview copy', (tester) async {
      await tester.pumpWidget(
        DemoApp(store: .memory(), initialUri: .parse('https://demo.example.com/?preset=kpop-club')),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(DemoKeys.feedTab));
      await tester.pumpAndSettle();

      expect(find.text('Still sample frame'), findsNothing);
      expect(find.text('Calm still preview'), findsOneWidget);
    });

    testWidgets('Home, Feed, and Profile keep extra scroll padding under the bars', (tester) async {
      _setViewport(tester, _phone);
      await tester.pumpWidget(
        DemoApp(store: .memory(), initialUri: .parse('https://demo.example.com/?preset=kpop-club')),
      );
      await tester.pumpAndSettle();

      _expectScrollPadding(tester);

      await tester.tap(find.byKey(DemoKeys.feedTab));
      await tester.pumpAndSettle();
      _expectScrollPadding(tester);

      await tester.tap(find.byKey(DemoKeys.profileTab));
      await tester.pumpAndSettle();
      _expectScrollPadding(tester);
    });
  });
}

void _setViewport(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void _expectCenteredColumn(WidgetTester tester) {
  final column = tester.getRect(find.byKey(DemoKeys.contentColumn));
  expect(column.width, lessThanOrEqualTo(720));
  expect(column.width, greaterThanOrEqualTo(680));
  expect(column.center.dx, closeTo(_desktop.width / 2, 1));
}

void _expectScrollPadding(WidgetTester tester) {
  final finder = find.byKey(DemoKeys.sectionScroll);
  final padding = tester.widget(finder) is ListView
      ? tester.widget<ListView>(finder).padding!
      : tester.widget<SingleChildScrollView>(finder).padding!;
  final resolved = padding.resolve(TextDirection.ltr);
  expect(resolved.top, greaterThanOrEqualTo(16));
  expect(resolved.bottom, greaterThanOrEqualTo(32));
}
