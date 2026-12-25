import 'package:demo/src/demo_keys.dart';
import 'package:demo/src/demo_presets.dart';
import 'package:demo/src/demo_shell.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:refuge_ui/refuge_ui.dart';

void main() {
  final kpopHostNote = DemoPreset.kpopClub.organizerSpotlight!.hostNote;

  group('?preset=kpop-club OrganizerSpotlightCard (#212)', () {
    testWidgets('renders Listening Party / Comeback spotlight and organizer-pinned host note', (
      tester,
    ) async {
      await tester.pumpWidget(
        DemoApp(initialUri: .parse('https://demo.refugesite.com/?preset=kpop-club')),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(DemoKeys.kpopSpotlight), findsOneWidget);
      expect(find.byKey(OrganizerSpotlightKeys.card), findsOneWidget);
      expect(find.text('Listening Party / Comeback Spotlight'), findsOneWidget);
      expect(find.text('Pinned by host'), findsOneWidget);
      expect(find.text(kpopHostNote), findsOneWidget);
      expect(find.byKey(OrganizerSpotlightKeys.editNote), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('other presets do not render the K-pop spotlight card', (tester) async {
      for (final slug in ['maker', 'study-group', 'run-club', 'golf-league']) {
        await tester.pumpWidget(
          DemoApp(initialUri: .parse('https://demo.refugesite.com/?preset=$slug')),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(DemoKeys.kpopSpotlight), findsNothing);
        expect(find.byKey(OrganizerSpotlightKeys.card), findsNothing);
        expect(find.text('Listening Party / Comeback Spotlight'), findsNothing);
        expect(find.text(kpopHostNote), findsNothing);
        expect(tester.takeException(), isNull);
      }
    });
  });
}
