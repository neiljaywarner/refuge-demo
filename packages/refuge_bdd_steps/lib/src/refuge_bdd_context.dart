import 'package:flutter/widgets.dart';
import 'package:refuge_testing/refuge_testing.dart';
import 'package:refuge_ui/refuge_ui.dart';

/// Mutable BDD arrangement state shared by precondition steps in a scenario.
final class RefugeBddContext {
  /// Creates default fixture preconditions.
  RefugeBddContext({
    this.tenant = TenantPack.belong,
    this.signedIn = false,
    this.sensoryMode = SensoryMode.sage,
    this.fontScale = 1.0,
    this.online = true,
  });

  /// Active tenant pack for the scenario.
  TenantPack tenant;

  /// Whether the demo member session is active.
  bool signedIn;

  /// Sensory theme for the fixture shell.
  SensoryMode sensoryMode;

  /// Text scale factor for accessibility checks.
  double fontScale;

  /// When false, the fixture shows an offline banner.
  bool online;

  /// Last [Navigator] pop token for `I go back`.
  Object? backRouteToken;

  /// Resolves the bottom-nav semantics id for a Gherkin tab name.
  static String semanticsIdForTab(String tab) => switch (tab.toLowerCase()) {
    'home' => RefugeSemantics.bottomNavTabHome,
    'notifications' => RefugeSemantics.bottomNavTabNotifications,
    'messages' => RefugeSemantics.bottomNavTabMessages,
    'search' => RefugeSemantics.bottomNavTabSearch,
    _ => throw ArgumentError('Unknown tab "$tab". Use home, notifications, messages, or search.'),
  };
}

/// Inherited scope so steps read the same context instance as the fixture app.
final class RefugeBddScope extends InheritedWidget {
  /// Wraps [child] with [context].
  const RefugeBddScope({required this.context, required super.child, super.key});

  /// Scenario state.
  final RefugeBddContext context;

  /// Lookup from [element]'s tree.
  static RefugeBddContext of(Element element) =>
      element.getInheritedWidgetOfExactType<RefugeBddScope>()!.context;

  @override
  bool updateShouldNotify(RefugeBddScope oldWidget) =>
      oldWidget.context.tenant != context.tenant ||
      oldWidget.context.signedIn != context.signedIn ||
      oldWidget.context.sensoryMode != context.sensoryMode ||
      oldWidget.context.fontScale != context.fontScale ||
      oldWidget.context.online != context.online;
}
