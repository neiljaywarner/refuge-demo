// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:refuge_ui/refuge_ui.dart';

void main() {
  const sampleGif = AttachMediaOption(
    id: 'g1',
    title: 'Warm coffee',
    stillUrl: 'https://m/g1/still.gif',
    animatedUrl: 'https://m/g1/anim.gif',
  );
  const sampleText = AttachMediaOption(
    id: 't1',
    title: 'Welcome home',
    stillUrl: 'https://m/t1/anim.gif',
    animatedUrl: 'https://m/t1/anim.gif',
    isAnimatedText: true,
  );

  Widget stubImage(BuildContext context, String url, {required bool isPlaying}) =>
      Center(child: Text('${isPlaying ? 'ANIM' : 'STILL'}:$url'));

  testWidgets('opens to Search GIFs & Animate Text tabs with GIPHY mark and 1-2 tap pick', (
    tester,
  ) async {
    AttachMediaOption? selected;
    var moreTapped = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: SensoryThemeData.getTheme(.sage),
        home: Scaffold(
          body: AttachMediaSheet(
            gifResults: const [sampleGif],
            animatedTextResults: const [sampleText],
            moreActions: [
              .new(label: 'Paste URL', icon: Icons.link, onTap: () => moreTapped = true),
            ],
            imageBuilder: stubImage,
            onSelect: (option) => selected = option,
          ),
        ),
      ),
    );

    expect(find.text('Search GIFs'), findsOneWidget);
    expect(find.text('Animate Text'), findsOneWidget);
    expect(find.byKey(const .new('giphy_attribution')), findsOneWidget);
    expect(find.text('Powered by GIPHY'), findsOneWidget);

    // Secondary options stay collapsed under More until tapped.
    expect(find.text('Paste URL'), findsNothing);
    await tester.tap(find.byKey(const .new('attach_media_more_button')));
    await tester.pump();
    expect(find.text('Paste URL'), findsOneWidget);
    await tester.tap(find.text('Paste URL'));
    expect(moreTapped, isTrue);

    // Pick GIF in 1 tap from Search GIFs tab.
    await tester.tap(find.byKey(const .new('attach_media_pick_g1')));
    expect(selected?.id, 'g1');

    // Switch to Animate Text tab (tap 1) and pick item (tap 2).
    await tester.tap(find.text('Animate Text'));
    await tester.pump();
    await tester.tap(find.byKey(const .new('attach_media_pick_t1')));
    expect(selected?.id, 't1');
    expect(selected?.isAnimatedText, isTrue);
  });

  testWidgets('AttachMediaSheet.show stays usable above 340px keyboard on 360x640 viewport', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const .new(360, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    AttachMediaOption? picked;

    await tester.pumpWidget(
      MaterialApp(
        theme: SensoryThemeData.getTheme(.clean),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(viewInsets: const .only(bottom: 340)),
          child: child!,
        ),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                picked = await AttachMediaSheet.show(
                  context,
                  gifResults: const [sampleGif],
                  errorMessage: 'GIF search is taking a brief breather.',
                  imageBuilder: stubImage,
                );
              },
              child: const Text('Open Picker'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open Picker'));
    await tester.pumpAndSettle();

    expect(find.byKey(const .new('attach_media_search_field')), findsOneWidget);
    expect(find.byKey(const .new('giphy_attribution')), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.byKey(const .new('attach_media_pick_g1')));
    await tester.tap(find.byKey(const .new('attach_media_pick_g1')));
    await tester.pumpAndSettle();
    expect(picked?.id, 'g1');
  });
}
