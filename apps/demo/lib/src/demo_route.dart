/// Canonical Demo Mode path.
const demoModePath = '/demo/kpop-club';

/// What a launch URL should show.
enum DemoRouteKind {
  /// Invite-only entry screen.
  inviteGate,

  /// Zero-login sandboxed demo.
  demoMode,

  /// Existing preset behavior.
  passthrough,
}

/// Resolved launch decision.
final class DemoRoute {
  /// Creates a [DemoRoute].
  const DemoRoute(this.kind, {this.canonicalPath});

  /// The type of route determined.
  final DemoRouteKind kind;

  /// Path the browser address bar should be replaced with, or null to leave it alone.
  final String? canonicalPath;
}

/// Resolves the [DemoRoute] based on the provided [uri] and [dedicatedHost] status.
DemoRoute resolveDemoRoute(Uri uri, {required bool dedicatedHost}) {
  final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
  final queryPreset = uri.queryParameters['preset'];

  // 1. path segments are [demo], [demomode], or [demo, anything]
  if (segments.isNotEmpty && segments.first.toLowerCase() == 'demo') {
    return const DemoRoute(DemoRouteKind.demoMode, canonicalPath: demoModePath);
  }
  if (segments.length == 1 && segments.first.toLowerCase() == 'demomode') {
    return const DemoRoute(DemoRouteKind.demoMode, canonicalPath: demoModePath);
  }

  // 2. query parameter preset equals kpop-club
  if (queryPreset == 'kpop-club') {
    return const DemoRoute(DemoRouteKind.demoMode, canonicalPath: demoModePath);
  }

  // 3. dedicatedHost is true AND no path segments AND preset is null/blank
  if (dedicatedHost && segments.isEmpty && (queryPreset == null || queryPreset.isEmpty)) {
    return const DemoRoute(DemoRouteKind.inviteGate, canonicalPath: null);
  }

  // 4. otherwise
  return const DemoRoute(DemoRouteKind.passthrough, canonicalPath: null);
}
