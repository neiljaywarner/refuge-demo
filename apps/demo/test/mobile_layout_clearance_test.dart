import 'package:demo/src/demo_keys.dart';
import 'package:demo/src/demo_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _phone = Size(390, 844);
const _safeArea = FakeViewPadding(top: 47, bottom: 34);
const _twoLineNote = 'Weekend CNC enclosure test fit for the shared shop bench tonight';
const _dmBody = 'Can I borrow the laser jig on Saturday?';

void main() {
  testWidgets('390x844 two-line composer keeps Post update above the bottom nav', (tester) async {
    _setPhoneViewport(tester);
    await tester.pumpWidget(DemoApp(store: DemoLocalStore.memory()));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(DemoKeys.postInput), _twoLineNote);
    await tester.pumpAndSettle();

    final submit = find.byKey(DemoKeys.postSubmit);
    final nav = tester.getRect(find.byType(NavigationBar));
    expect(tester.getRect(submit).bottom, lessThanOrEqualTo(nav.top));
    expect(submit.hitTestable(), findsOneWidget);

    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text(_twoLineNote), findsWidgets);
  });

  testWidgets('390x844 newly sent DM sits fully above the bottom nav', (tester) async {
    _setPhoneViewport(tester);
    await tester.pumpWidget(DemoApp(store: DemoLocalStore.memory()));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(DemoKeys.dmSubmit));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(DemoKeys.dmInput), _dmBody);
    await tester.pumpAndSettle();
    await _nudgeSubmitTowardNav(tester, find.byKey(DemoKeys.dmSubmit));

    await tester.tap(find.byKey(DemoKeys.dmSubmit));
    await tester.pumpAndSettle();

    final listed = find.descendant(of: find.byType(ListTile), matching: find.text(_dmBody));
    expect(listed, findsOneWidget);
    expect(
      tester.getRect(listed).bottom,
      lessThanOrEqualTo(tester.getRect(find.byType(NavigationBar)).top),
    );
  });
}

void _setPhoneViewport(WidgetTester tester) {
  tester.view.physicalSize = _phone;
  tester.view.devicePixelRatio = 1;
  tester.view.padding = _safeArea;
  tester.view.viewPadding = _safeArea;
  addTearDown(tester.view.reset);
}

Future<void> _nudgeSubmitTowardNav(WidgetTester tester, Finder submit) async {
  final navTop = tester.getRect(find.byType(NavigationBar)).top;
  final scrollable = tester.state<ScrollableState>(
    find.ancestor(of: submit, matching: find.byType(Scrollable)),
  );
  for (var i = 0; i < 80; i++) {
    final rect = tester.getRect(submit);
    if (rect.bottom <= navTop && rect.bottom >= navTop - 16) return;
    final delta = rect.bottom > navTop ? 12.0 : -12.0;
    final next = (scrollable.position.pixels + delta).clamp(
      0.0,
      scrollable.position.maxScrollExtent,
    );
    if (next == scrollable.position.pixels) return;
    scrollable.position.jumpTo(next);
    await tester.pump();
  }
}
