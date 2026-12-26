import 'package:demo/src/demo_keys.dart';
import 'package:demo/src/demo_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _kpopUri = 'https://demo.refugesite.com/?preset=kpop-club';
const _kpopPostTitle = 'Friday comeback countdown: pick your listening wave above';
const _makerPostTitle = 'Quiet workspace setup for weekend electronics projects';

Future<void> _pumpKpop(WidgetTester tester, {DemoLocalStore? store, Uri? uri}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    DemoApp(store: store ?? DemoLocalStore.memory(), initialUri: uri ?? .parse(_kpopUri)),
  );
  await tester.pumpAndSettle();
}

Future<void> _switchRole(WidgetTester tester, Key key) async {
  final chip = find.byKey(key);
  await tester.ensureVisible(chip);
  await tester.tap(chip);
  await tester.pumpAndSettle();
}

void main() {
  group('Organizer / Member moderation preview (Part of #212)', () {
    testWidgets('defaults to Member view with Invite-only badge and no organizer controls', (
      tester,
    ) async {
      await _pumpKpop(tester);

      expect(find.byKey(DemoKeys.roleSwitch), findsOneWidget);
      expect(find.text('Demo preview'), findsWidgets);
      expect(find.textContaining('Preview as: Member'), findsOneWidget);
      expect(find.byKey(DemoKeys.inviteOnlyBadge), findsOneWidget);
      expect(find.text('Invite-only'), findsOneWidget);
      expect(find.byKey(DemoKeys.pauseSpaceToggle), findsNothing);
      expect(find.text('Pause space'), findsNothing);
      expect(find.byKey(DemoKeys.hidePost('kp-post-1')), findsNothing);
      expect(find.text('Hide post'), findsNothing);
      expect(find.byKey(DemoKeys.restoreHiddenPosts), findsNothing);
      expect(find.text(_kpopPostTitle), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('switching to Organizer view reveals Pause space and Hide post as a demo preview', (
      tester,
    ) async {
      await _pumpKpop(tester);
      await _switchRole(tester, DemoKeys.roleOrganizer);

      expect(find.byKey(DemoKeys.pauseSpaceToggle), findsOneWidget);
      expect(find.text('Pause space'), findsOneWidget);
      expect(find.textContaining('Demo preview'), findsWidgets);
      final hide = find.byKey(DemoKeys.hidePost('kp-post-1'));
      await tester.ensureVisible(hide);
      expect(hide, findsOneWidget);
      expect(find.text('Hide post'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('hiding a post removes it from Organizer and Member views until restored', (
      tester,
    ) async {
      await _pumpKpop(tester);
      await _switchRole(tester, DemoKeys.roleOrganizer);

      final hide = find.byKey(DemoKeys.hidePost('kp-post-1'));
      await tester.ensureVisible(hide);
      await tester.tap(hide);
      await tester.pumpAndSettle();

      expect(find.text(_kpopPostTitle), findsNothing);
      expect(find.byKey(DemoKeys.restoreHiddenPosts), findsOneWidget);
      expect(find.text('1 hidden · Restore'), findsOneWidget);

      await _switchRole(tester, DemoKeys.roleMember);
      expect(find.text(_kpopPostTitle), findsNothing);
      expect(find.byKey(DemoKeys.hidePost('kp-post-1')), findsNothing);
      expect(find.byKey(DemoKeys.restoreHiddenPosts), findsNothing);

      await _switchRole(tester, DemoKeys.roleOrganizer);
      final restore = find.byKey(DemoKeys.restoreHiddenPosts);
      await tester.ensureVisible(restore);
      await tester.tap(restore);
      await tester.pumpAndSettle();

      expect(find.text(_kpopPostTitle), findsOneWidget);
      expect(find.byKey(DemoKeys.restoreHiddenPosts), findsNothing);

      await _switchRole(tester, DemoKeys.roleMember);
      expect(find.text(_kpopPostTitle), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('pausing a space shows the banner and blocks Member posts until resumed', (
      tester,
    ) async {
      await _pumpKpop(tester);
      await _switchRole(tester, DemoKeys.roleOrganizer);

      final pause = find.byKey(DemoKeys.pauseSpaceToggle);
      await tester.ensureVisible(pause);
      await tester.tap(pause);
      await tester.pumpAndSettle();

      expect(find.byKey(DemoKeys.pausedSpaceBanner), findsOneWidget);
      expect(find.text('Space paused by organizer · Demo preview'), findsOneWidget);
      expect(find.text('Resume space'), findsOneWidget);

      await _switchRole(tester, DemoKeys.roleMember);
      expect(find.byKey(DemoKeys.pausedSpaceBanner), findsOneWidget);
      expect(find.byKey(DemoKeys.pauseSpaceToggle), findsNothing);
      expect(find.byKey(DemoKeys.pausedComposerNotice), findsOneWidget);
      expect(tester.widget<TextField>(find.byKey(DemoKeys.postInput)).enabled, isFalse);

      final input = find.byKey(DemoKeys.postInput);
      await tester.ensureVisible(input);
      await tester.enterText(input, 'Should not post while paused');
      await tester.ensureVisible(find.byKey(DemoKeys.postSubmit));
      await tester.tap(find.byKey(DemoKeys.postSubmit));
      await tester.pumpAndSettle();
      expect(find.text('Should not post while paused'), findsNothing);

      await _switchRole(tester, DemoKeys.roleOrganizer);
      final resume = find.byKey(DemoKeys.pauseSpaceToggle);
      await tester.ensureVisible(resume);
      await tester.tap(resume);
      await tester.pumpAndSettle();

      expect(find.byKey(DemoKeys.pausedSpaceBanner), findsNothing);
      expect(find.text('Pause space'), findsOneWidget);

      await _switchRole(tester, DemoKeys.roleMember);
      expect(find.byKey(DemoKeys.pausedComposerNotice), findsNothing);
      final resumedInput = find.byKey(DemoKeys.postInput);
      await tester.ensureVisible(resumedInput);
      await tester.tap(resumedInput);
      await tester.pump();
      await tester.enterText(resumedInput, 'Calm note after resume');
      await tester.ensureVisible(find.byKey(DemoKeys.postSubmit));
      await tester.tap(find.byKey(DemoKeys.postSubmit));
      await tester.pumpAndSettle();
      expect(find.text('Calm note after resume'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('standalone K-pop host keeps the Member default and Invite-only badge', (
      tester,
    ) async {
      await _pumpKpop(tester, uri: .parse('https://kpopdemo.example.com/'));

      expect(find.text('Starlight Listening Club'), findsWidgets);
      expect(find.byKey(DemoKeys.roleSwitch), findsOneWidget);
      expect(find.byKey(DemoKeys.inviteOnlyBadge), findsOneWidget);
      expect(find.byKey(DemoKeys.pauseSpaceToggle), findsNothing);
      expect(find.text('Hide post'), findsNothing);
      expect(find.byKey(DemoKeys.presetChip('kpop-club')), findsNothing);
    });

    testWidgets('maker preset degrades cleanly with the same Member-default preview', (
      tester,
    ) async {
      await tester.pumpWidget(DemoApp(store: DemoLocalStore.memory()));
      await tester.pumpAndSettle();

      expect(find.text('Northstar Maker Collective'), findsWidgets);
      expect(find.byKey(DemoKeys.roleSwitch), findsOneWidget);
      expect(find.byKey(DemoKeys.inviteOnlyBadge), findsOneWidget);
      expect(find.byKey(DemoKeys.pauseSpaceToggle), findsNothing);
      expect(find.text(_makerPostTitle), findsOneWidget);
      expect(find.text('Hide post'), findsNothing);
    });
  });
}
