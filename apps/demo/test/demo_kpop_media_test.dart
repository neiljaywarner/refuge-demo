import 'package:demo/src/demo_keys.dart';
import 'package:demo/src/demo_presets.dart';
import 'package:demo/src/demo_shell.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:refuge_ui/refuge_ui.dart';

void main() {
  group('?preset=kpop-club calm media integration (#212)', () {
    testWidgets('seeded listening party post renders static-first CalmGifPreview and toggles', (
      tester,
    ) async {
      await tester.pumpWidget(
        DemoApp(initialUri: .parse('https://demo.refugesite.com/?preset=kpop-club')),
      );
      await tester.pumpAndSettle();

      final preview = find.byKey(DemoKeys.postCardMedia('kp-post-1'));
      expect(preview, findsOneWidget);
      expect(find.text('Still sample frame'), findsOneWidget);
      expect(find.text('Playing calm sample loop'), findsNothing);

      await tester.ensureVisible(preview);
      await tester.tap(preview);
      await tester.pumpAndSettle();

      expect(find.text('Playing calm sample loop'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('2-tap AttachMediaSheet attaches calm GIF and persists via PostMetadata.extra', (
      tester,
    ) async {
      final store = DemoLocalStore.memory();
      await tester.pumpWidget(
        DemoApp(store: store, initialUri: .parse('https://demo.refugesite.com/?preset=kpop-club')),
      );
      await tester.pumpAndSettle();

      final attachButton = find.byKey(DemoKeys.postAttachMedia);
      await tester.ensureVisible(attachButton);
      await tester.tap(attachButton);
      await tester.pumpAndSettle();

      expect(find.byType(AttachMediaSheet), findsOneWidget);
      expect(find.byKey(const Key('giphy_attribution')), findsOneWidget);

      final vinylPick = find.byKey(const Key('attach_media_pick_kpop-vinyl-spin'));
      await tester.ensureVisible(vinylPick);
      await tester.tap(vinylPick);
      await tester.pumpAndSettle();

      expect(find.byKey(DemoKeys.postAttachedPreview), findsOneWidget);

      await tester.ensureVisible(find.byKey(DemoKeys.postSubmit));
      await tester.tap(find.byKey(DemoKeys.postSubmit));
      await tester.pumpAndSettle();

      expect(find.byKey(DemoKeys.postAttachedPreview), findsNothing);
      final saved = store.loadVisitorPosts(scopeKey: 'kpop-club');
      expect(saved, hasLength(1));
      final savedMedia = readCalmMedia(saved.first);
      expect(savedMedia?.id, 'kpop-vinyl-spin');
      expect(find.byKey(DemoKeys.postCardMedia(saved.first.id)), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('switching presets while Attach Media is open discards the stale pick (#216)', (
      tester,
    ) async {
      final store = DemoLocalStore.memory();
      await tester.pumpWidget(DemoApp(store: store, initialPreset: .kpopClub));
      await tester.pumpAndSettle();

      final attachButton = find.byKey(DemoKeys.postAttachMedia);
      await tester.ensureVisible(attachButton);
      await tester.tap(attachButton);
      await tester.pumpAndSettle();
      expect(find.byType(AttachMediaSheet), findsOneWidget);

      await tester.pumpWidget(DemoApp(store: store, initialPreset: .maker));
      await tester.pump();
      expect(find.byType(AttachMediaSheet), findsOneWidget);
      expect(find.text('Northstar Maker Collective'), findsWidgets);

      final vinylPick = find.byKey(const Key('attach_media_pick_kpop-vinyl-spin'));
      await tester.ensureVisible(vinylPick);
      await tester.tap(vinylPick);
      await tester.pumpAndSettle();

      expect(find.byType(AttachMediaSheet), findsNothing);
      expect(find.byKey(DemoKeys.postAttachedPreview), findsNothing);
      expect(store.loadVisitorPosts(scopeKey: 'maker'), isEmpty);
      expect(store.loadVisitorPosts(scopeKey: 'kpop-club'), isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('reduced motion keeps CalmGifPreview strictly still on tap', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        disableAnimations: true,
        reduceMotion: true,
      );
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

      await tester.pumpWidget(
        DemoApp(initialUri: .parse('https://demo.refugesite.com/?preset=kpop-club')),
      );
      await tester.pumpAndSettle();

      final preview = find.byKey(DemoKeys.postCardMedia('kp-post-1'));
      await tester.ensureVisible(preview);
      await tester.tap(preview);
      await tester.pumpAndSettle();

      expect(find.text('Still sample frame'), findsOneWidget);
      expect(find.text('Playing calm sample loop'), findsNothing);
      expect(find.text('GIF · Still'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
