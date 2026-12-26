import 'package:demo/src/demo_keys.dart';
import 'package:demo/src/demo_presets.dart';
import 'package:demo/src/demo_shell.dart';
import 'package:demo/src/refuge_preteen_safety_preview.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:refuge_core/refuge_core.dart';

const _kpopUri = 'https://demo.refugesite.com/?preset=kpop-club';
const _makerUri = 'https://demo.refugesite.com/';

void main() {
  group('K-pop preset enables shared preteen-safe defaults (#243)', () {
    test('only the kpop-club preset turns on mutual-opt-in DMs', () {
      expect(DemoPreset.kpopClub.safetyPolicy, SafetyPolicy.preteenSafe);
      expect(DemoPreset.maker.safetyPolicy, SafetyPolicy.open);
      expect(DemoPreset.studyGroup.safetyPolicy, SafetyPolicy.open);
    });

    testWidgets('kpop-club blocks a DM until both members opt in', (tester) async {
      final store = DemoLocalStore.memory();
      await tester.pumpWidget(DemoApp(store: store, initialUri: .parse(_kpopUri)));
      await tester.pumpAndSettle();

      const body = 'Quiet hello after both members opted in.';
      await tester.ensureVisible(find.byKey(DemoKeys.dmRecipient('kp-p2')));
      await tester.tap(find.byKey(DemoKeys.dmRecipient('kp-p2')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(DemoKeys.dmInput));
      await tester.enterText(find.byKey(DemoKeys.dmInput), body);
      await tester.ensureVisible(find.byKey(DemoKeys.dmSubmit));
      await tester.tap(find.byKey(DemoKeys.dmSubmit));
      await tester.pumpAndSettle();
      expect(store.loadDirectMessages(scopeKey: 'kpop-club'), isEmpty);

      await tester.ensureVisible(find.byKey(RefugeSafetyPreviewKeys.visitorDmOptIn));
      await tester.tap(find.byKey(RefugeSafetyPreviewKeys.visitorDmOptIn));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(DemoKeys.dmSubmit));
      await tester.tap(find.byKey(DemoKeys.dmSubmit));
      await tester.pumpAndSettle();
      expect(store.loadDirectMessages(scopeKey: 'kpop-club'), isEmpty);

      await tester.ensureVisible(find.byKey(RefugeSafetyPreviewKeys.recipientDmOptIn));
      await tester.tap(find.byKey(RefugeSafetyPreviewKeys.recipientDmOptIn));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(DemoKeys.dmSubmit));
      await tester.tap(find.byKey(DemoKeys.dmSubmit));
      await tester.pumpAndSettle();
      expect(store.loadDirectMessages(scopeKey: 'kpop-club').single.body, body);
    });

    testWidgets('maker demo still sends a DM without opt-in', (tester) async {
      final store = DemoLocalStore.memory();
      await tester.pumpWidget(DemoApp(store: store, initialUri: .parse(_makerUri)));
      await tester.pumpAndSettle();

      const body = 'Can I borrow the laser jig on Saturday?';
      await tester.ensureVisible(find.byKey(DemoKeys.dmInput));
      await tester.enterText(find.byKey(DemoKeys.dmInput), body);
      await tester.ensureVisible(find.byKey(DemoKeys.dmSubmit));
      await tester.tap(find.byKey(DemoKeys.dmSubmit));
      await tester.pumpAndSettle();
      expect(store.loadDirectMessages().single.body, body);
    });

    testWidgets('organizer sees mute and the audit log after a report', (tester) async {
      await tester.pumpWidget(DemoApp(store: .memory(), initialUri: .parse(_kpopUri)));
      await tester.pumpAndSettle();

      final report = find.byKey(RefugeSafetyPreviewKeys.reportPost('kp-post-1'));
      await tester.ensureVisible(report);
      await tester.tap(report);
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(DemoKeys.roleOrganizer));
      await tester.tap(find.byKey(DemoKeys.roleOrganizer));
      await tester.pumpAndSettle();

      expect(find.byKey(RefugeSafetyPreviewKeys.auditLog), findsOneWidget);
      expect(find.text('report · kp-post-1'), findsOneWidget);

      final mute = find.byKey(RefugeSafetyPreviewKeys.muteMember('kp-p2'));
      await tester.ensureVisible(mute);
      await tester.tap(mute);
      await tester.pumpAndSettle();
      expect(find.text('mute · kp-p2'), findsOneWidget);
    });

    testWidgets('blocked DM send explains that mutual opt-in is still off', (tester) async {
      final store = DemoLocalStore.memory();
      await tester.pumpWidget(DemoApp(store: store, initialUri: .parse(_kpopUri)));
      await tester.pumpAndSettle();

      const blocked = 'Direct messages stay off until both members allow them.';
      expect(find.text(blocked), findsOneWidget);
      expect(tester.widget<FilledButton>(find.byKey(DemoKeys.dmSubmit)).onPressed, isNull);

      await tester.ensureVisible(find.byKey(DemoKeys.dmInput));
      await tester.enterText(find.byKey(DemoKeys.dmInput), 'Quiet hello before opt-in.');
      await tester.testTextInput.receiveAction(.send);
      await tester.pumpAndSettle();
      expect(store.loadDirectMessages(scopeKey: 'kpop-club'), isEmpty);
      expect(find.text(blocked), findsOneWidget);
    });

    testWidgets('Report Post on Home and Feed does not duplicate the shared audit row', (
      tester,
    ) async {
      await tester.pumpWidget(DemoApp(store: .memory(), initialUri: .parse(_kpopUri)));
      await tester.pumpAndSettle();

      final homeReport = find.byKey(RefugeSafetyPreviewKeys.reportPost('kp-post-1'));
      await tester.ensureVisible(homeReport);
      await tester.tap(homeReport);
      await tester.pumpAndSettle();
      await tester.ensureVisible(homeReport);
      await tester.tap(homeReport);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(DemoKeys.feedTab));
      await tester.pumpAndSettle();
      final feedReport = find.byKey(RefugeSafetyPreviewKeys.reportPost('kp-post-1'));
      await tester.scrollUntilVisible(feedReport, 240);
      await tester.pumpAndSettle();
      await tester.tap(feedReport);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(DemoKeys.homeTab));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(DemoKeys.roleOrganizer));
      await tester.tap(find.byKey(DemoKeys.roleOrganizer));
      await tester.pumpAndSettle();

      expect(find.text('report · kp-post-1'), findsOneWidget);
      expect(find.byKey(RefugeSafetyPreviewKeys.dismissReport('kp-post-1')), findsWidgets);
    });

    testWidgets('Dismiss clears the demo queue and the shared moderator queue', (tester) async {
      await tester.pumpWidget(DemoApp(store: .memory(), initialUri: .parse(_kpopUri)));
      await tester.pumpAndSettle();

      final report = find.byKey(RefugeSafetyPreviewKeys.reportPost('kp-post-1'));
      await tester.ensureVisible(report);
      await tester.tap(report);
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(DemoKeys.roleOrganizer));
      await tester.tap(find.byKey(DemoKeys.roleOrganizer));
      await tester.pumpAndSettle();
      final dismiss = find.byKey(RefugeSafetyPreviewKeys.dismissReport('kp-post-1'));
      expect(dismiss, findsWidgets);
      await tester.ensureVisible(dismiss.first);
      await tester.tap(dismiss.first);
      await tester.pumpAndSettle();
      expect(find.byKey(RefugeSafetyPreviewKeys.dismissReport('kp-post-1')), findsNothing);
      expect(find.text('No reported posts in this demo preview.'), findsWidgets);

      await tester.ensureVisible(find.byKey(DemoKeys.roleMember));
      await tester.tap(find.byKey(DemoKeys.roleMember));
      await tester.pumpAndSettle();
      await tester.ensureVisible(report);
      await tester.tap(report);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(DemoKeys.roleOrganizer));
      await tester.tap(find.byKey(DemoKeys.roleOrganizer));
      await tester.pumpAndSettle();
      expect(find.byKey(RefugeSafetyPreviewKeys.dismissReport('kp-post-1')), findsWidgets);
    });
  });
}
