import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:refuge_core/refuge_core.dart';
import 'package:demo/src/demo_entry_widgets.dart';
import 'package:demo/src/demo_keys.dart';
import 'package:demo/src/demo_moderation_preview.dart';
import 'package:demo/src/refuge_preteen_safety_preview.dart';

Widget _mobileScaledApp(Widget child) => MaterialApp(
  home: MediaQuery(
    data: const MediaQueryData(
      size: Size(375, 812),
      textScaler: TextScaler.linear(2.0),
    ),
    child: child,
  ),
);

void main() {
  testWidgets('invite-only entry and demo banner fit 375px at 2.0x text scale', (tester) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _mobileScaledApp(
        Column(
          children: [
            DemoModeBanner(onRealSignIn: () {}),
            Expanded(child: InviteOnlyEntry(onTryDemo: () {})),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byKey(DemoEntryKeys.demoBanner), findsOneWidget);
    expect(find.byKey(DemoEntryKeys.inviteGate), findsOneWidget);

    final handle = tester.ensureSemantics();
    expect(tester.getSemantics(find.byKey(DemoEntryKeys.tryDemoButton)).label, isNotEmpty);
    expect(tester.getSemantics(find.byKey(DemoEntryKeys.realSignInButton)).label, isNotEmpty);
    handle.dispose();
  });

  testWidgets('preteen safety and moderation preview fit 375px at 2.0x text scale', (tester) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final safetyPreview = RefugePreteenSafetyPreview()..onBlur = (_) {};
    safetyPreview.report(
      DemoPost(
        id: 'post-1',
        authorId: 'member-1',
        authorName: 'Mina',
        authorHandle: '@mina',
        spaceName: 'General',
        title: 'Comeback listening party spoilers',
        body: 'Tracklist notes for tonight.',
        createdAt: DateTime.utc(2026, 12, 29),
      ),
    );
    final moderationPreview = DemoModerationPreview()
      ..setRole(.organizer)
      ..hidePost('post-1');

    await tester.pumpWidget(
      _mobileScaledApp(
        Scaffold(
          body: SingleChildScrollView(
            padding: const .all(12),
            child: Column(
              crossAxisAlignment: .stretch,
              children: [
                DemoModerationHeader(preview: moderationPreview, onChanged: () {}),
                const SizedBox(height: 8),
                const DmGuardrailsBadge(),
                const SizedBox(height: 8),
                ReportPostButton(postId: 'post-1', onReport: () {}),
                const SizedBox(height: 8),
                OrganizerReportQueue(
                  preview: safetyPreview,
                  onDismiss: (_) {},
                  onHide: (_) {},
                ),
                const SizedBox(height: 8),
                const PausedComposerNotice(),
                const SizedBox(height: 8),
                MutualDmOptInControls(
                  visitorAllows: false,
                  recipientAllows: true,
                  recipientName: 'Mina',
                  onVisitorChanged: (_) {},
                  onRecipientChanged: (_) {},
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    final handle = tester.ensureSemantics();
    expect(tester.getSemantics(find.byKey(DemoKeys.pauseSpaceToggle)).label, isNotEmpty);
    expect(
      tester.getSemantics(find.byKey(RefugeSafetyPreviewKeys.reportPost('post-1'))).label,
      isNotEmpty,
    );
    handle.dispose();
  });
}
