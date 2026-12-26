import 'package:demo/src/demo_keys.dart';
import 'package:demo/src/demo_shell.dart';
import 'package:demo/src/refuge_preteen_safety_preview.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('?preset=kpop-club 390x844 bottom-nav clearance (#212)', () {
    testWidgets('2-line composer keeps Post update clear of the bottom nav and tappable', (
      tester,
    ) async {
      _useMobileViewport(tester);
      final store = DemoLocalStore.memory();
      await tester.pumpWidget(
        DemoApp(store: store, initialUri: .parse('https://demo.refugesite.com/?preset=kpop-club')),
      );
      await tester.pumpAndSettle();

      final input = find.byKey(DemoKeys.postInput);
      await tester.ensureVisible(input);
      await tester.enterText(input, 'Quiet listening notes\nSecond line stays calm');
      await tester.pumpAndSettle();

      final submit = find.byKey(DemoKeys.postSubmit);
      await tester.ensureVisible(submit);
      await tester.pumpAndSettle();
      _expectClearsBottomNav(tester, submit);

      await tester.tap(submit);
      await tester.pumpAndSettle();

      expect(store.loadVisitorPosts(scopeKey: 'kpop-club'), hasLength(1));
      expect(find.text('Quiet listening notes\nSecond line stays calm'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('newly sent direct message clears the bottom navigation bar', (tester) async {
      _useMobileViewport(tester);
      final store = DemoLocalStore.memory();
      await tester.pumpWidget(
        DemoApp(store: store, initialUri: .parse('https://demo.refugesite.com/?preset=kpop-club')),
      );
      await tester.pumpAndSettle();

      const body = 'Saving a seat for the quiet recap wave.';
      await tester.ensureVisible(find.byKey(DemoKeys.dmRecipient('kp-p2')));
      await tester.tap(find.byKey(DemoKeys.dmRecipient('kp-p2')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(RefugeSafetyPreviewKeys.visitorDmOptIn));
      await tester.tap(find.byKey(RefugeSafetyPreviewKeys.visitorDmOptIn));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(RefugeSafetyPreviewKeys.recipientDmOptIn));
      await tester.tap(find.byKey(RefugeSafetyPreviewKeys.recipientDmOptIn));
      await tester.pumpAndSettle();

      final input = find.byKey(DemoKeys.dmInput);
      await tester.ensureVisible(input);
      await tester.enterText(input, body);
      await tester.pumpAndSettle();

      final send = find.byKey(DemoKeys.dmSubmit);
      await tester.ensureVisible(send);
      await tester.tap(send);
      await tester.pumpAndSettle();

      final sent = find.text(body);
      expect(sent, findsOneWidget);
      await tester.ensureVisible(sent);
      await tester.pumpAndSettle();
      _expectClearsBottomNav(tester, sent);
      expect(store.loadDirectMessages(scopeKey: 'kpop-club').single.body, body);
      expect(tester.takeException(), isNull);
    });
  });
}

void _useMobileViewport(WidgetTester tester) {
  tester.view.physicalSize = const .new(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

void _expectClearsBottomNav(WidgetTester tester, Finder finder) {
  final target = tester.getRect(finder);
  final nav = tester.getRect(find.byType(NavigationBar));
  expect(target.bottom, lessThanOrEqualTo(nav.top));
  expect(target.top, greaterThanOrEqualTo(0));
}
