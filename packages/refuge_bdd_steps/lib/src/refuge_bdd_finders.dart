import 'package:flutter_test/flutter_test.dart';
import 'package:refuge_testing/refuge_testing.dart';

/// Finder helpers for semantics-identifier based BDD steps.
abstract final class RefugeBddFinders {
  /// Finds a widget by [Semantics.identifier].
  static Finder bySemanticsId(String id) => find.bySemanticsIdentifier(id);

  /// Fails with [RefugeSemantics.missingContractHint] and nearby contract ids.
  static Never failMissingSemanticsId(WidgetTester tester, String id, {String? action}) {
    final onScreen = _identifiersOnScreen(tester);
    final closest = _closestContractIds(id, onScreen);
    final suffix = closest.isEmpty ? '' : ' On screen contract ids: ${closest.join(', ')}.';
    final verb = action ?? 'find';
    final hint = RefugeSemantics.published.contains(id)
        ? RefugeSemantics.missingContractHint(id)
        : 'Maestro/BDD: semantics id "$id" is not on screen.';
    fail('$hint Could not $verb id "$id".$suffix');
  }

  static Set<String> _identifiersOnScreen(WidgetTester tester) => {
    for (final id in RefugeSemantics.published)
      if (tester.any(find.bySemanticsIdentifier(id))) id,
  };

  static List<String> _closestContractIds(String target, Set<String> onScreen) {
    if (onScreen.isEmpty) {
      return RefugeSemantics.published.take(4).toList();
    }
    final scored = onScreen.map((id) {
      final distance = _levenshtein(target, id);
      return (id, distance);
    }).toList()..sort((a, b) => a.$2.compareTo(b.$2));
    return scored.take(4).map((e) => e.$1).toList();
  }

  static int _levenshtein(String a, String b) {
    if (a == b) return 0;
    if (a.isEmpty) return b.length;
    if (b.isEmpty) return a.length;
    final previous = List<int>.generate(b.length + 1, (i) => i);
    for (var i = 0; i < a.length; i++) {
      var corner = i;
      var current = i + 1;
      for (var j = 0; j < b.length; j++) {
        final nextCorner = corner;
        corner = current;
        current = previous[j + 1];
        final cost = a.codeUnitAt(i) == b.codeUnitAt(j) ? 0 : 1;
        previous[j + 1] = [
          previous[j] + 1,
          current + 1,
          nextCorner + cost,
        ].reduce((v, e) => v < e ? v : e);
      }
    }
    return previous[b.length];
  }
}
