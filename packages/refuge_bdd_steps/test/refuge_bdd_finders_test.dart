import 'package:flutter_test/flutter_test.dart';
import 'package:refuge_bdd_steps/src/refuge_bdd_finders.dart';
import 'package:refuge_bdd_steps/src/refuge_bdd_step_support.dart';
import 'package:refuge_testing/refuge_testing.dart';

void main() {
  testWidgets('tap and see semantics ids on the fixture app', (tester) async {
    await pumpRefugeBddFixture(tester);
    await tapSemanticsId(tester, RefugeSemantics.feedTab);
    expectSemanticsIdVisible(tester, RefugeSemantics.belongBottomNav);
  });

  testWidgets('missing id failure mentions contract hints', (tester) async {
    await pumpRefugeBddFixture(tester);
    expect(
      () => expectSemanticsIdVisible(tester, RefugeSemantics.profileAvatarButton),
      throwsA(predicate<dynamic>((e) => e is TestFailure && e.message!.contains('feed_tab'))),
    );
  });

  testWidgets('bySemanticsId works when semantics are enabled', (tester) async {
    await pumpRefugeBddFixture(tester);
    expect(RefugeBddFinders.bySemanticsId(RefugeSemantics.feedTab), findsOneWidget);
  });
}
