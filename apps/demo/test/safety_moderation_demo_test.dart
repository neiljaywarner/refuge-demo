import 'package:demo/src/demo_keys.dart';
import 'package:demo/src/demo_presets.dart';
import 'package:demo/src/demo_shell.dart';
import 'package:demo/src/refuge_preteen_safety_preview.dart';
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
      expect(find.textContaining('report'), findsWidgets);

      final mute = find.byKey(RefugeSafetyPreviewKeys.muteMember('kp-p2'));
      await tester.ensureVisible(mute);
      await tester.tap(mute);
      await tester.pumpAndSettle();
      expect(find.textContaining('mute'), findsWidgets);
    });
  });
}
