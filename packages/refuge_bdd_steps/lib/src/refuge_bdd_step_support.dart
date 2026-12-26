import 'package:flutter_test/flutter_test.dart';
import 'package:refuge_bdd_steps/src/refuge_bdd_context.dart';
import 'package:refuge_bdd_steps/src/refuge_bdd_finders.dart';
import 'package:refuge_bdd_steps/src/refuge_bdd_fixture_app.dart';
import 'package:refuge_testing/refuge_testing.dart';

/// Pumps [RefugeBddFixtureApp] with a fresh [RefugeBddContext].
Future<void> pumpRefugeBddFixture(WidgetTester tester, {RefugeBddContext? context}) async {
  final ctx = context ?? RefugeBddContext();
  await tester.pumpWidget(RefugeBddFixtureApp(context: ctx));
  await tester.pumpAndSettle();
}

/// Mutates the active scenario context and rebuilds the fixture.
Future<void> mutateRefugeBddContext(
  WidgetTester tester,
  void Function(RefugeBddContext context) mutate,
) async {
  final scope = tester.element(find.byType(RefugeBddScope));
  final ctx = RefugeBddScope.of(scope);
  mutate(ctx);
  await tester.pumpWidget(RefugeBddFixtureApp(context: ctx));
  await tester.pumpAndSettle();
}

/// Taps a published semantics [id] or fails with contract hints.
Future<void> tapSemanticsId(WidgetTester tester, String id) async {
  final finder = RefugeBddFinders.bySemanticsId(id);
  if (tester.any(finder)) {
    await tester.tap(finder);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    return;
  }
  RefugeBddFinders.failMissingSemanticsId(tester, id, action: 'tap');
}

/// Asserts [id] is visible on screen.
void expectSemanticsIdVisible(WidgetTester tester, String id) {
  final finder = RefugeBddFinders.bySemanticsId(id);
  if (!tester.any(finder)) {
    RefugeBddFinders.failMissingSemanticsId(tester, id, action: 'see');
  }
  expect(finder, findsOneWidget);
}

/// Asserts [id] is absent.
void expectSemanticsIdHidden(WidgetTester tester, String id) {
  expect(RefugeBddFinders.bySemanticsId(id), findsNothing);
}

/// Maps Gherkin tenant slug to [TenantPack].
TenantPack tenantPackForSlug(String slug) => TenantPack.forSlug(slug);
