import 'package:flutter_test/flutter_test.dart';
import 'package:demo/src/demo_route.dart';

void main() {
  group('resolveDemoRoute', () {
    test('path segments /demo', () {
      final result = resolveDemoRoute(Uri.parse('/demo'), dedicatedHost: false);
      expect(result.kind, DemoRouteKind.demoMode);
      expect(result.canonicalPath, demoModePath);
    });

    test('path segments /demomode', () {
      final result = resolveDemoRoute(Uri.parse('/demomode'), dedicatedHost: false);
      expect(result.kind, DemoRouteKind.demoMode);
      expect(result.canonicalPath, demoModePath);
    });

    test('path segments /demo/kpop-club', () {
      final result = resolveDemoRoute(Uri.parse('/demo/kpop-club'), dedicatedHost: false);
      expect(result.kind, DemoRouteKind.demoMode);
      expect(result.canonicalPath, demoModePath);
    });

    test('path segments /demo/kpop-club/ (trailing slash)', () {
      final result = resolveDemoRoute(Uri.parse('/demo/kpop-club/'), dedicatedHost: false);
      expect(result.kind, DemoRouteKind.demoMode);
      expect(result.canonicalPath, demoModePath);
    });

    test('query parameter preset=kpop-club', () {
      final result = resolveDemoRoute(Uri.parse('/?preset=kpop-club'), dedicatedHost: false);
      expect(result.kind, DemoRouteKind.demoMode);
      expect(result.canonicalPath, demoModePath);
    });

    test('dedicated host with empty path', () {
      final result = resolveDemoRoute(Uri.parse('/'), dedicatedHost: true);
      expect(result.kind, DemoRouteKind.inviteGate);
      expect(result.canonicalPath, isNull);
    });

    test('non-dedicated host with empty path', () {
      final result = resolveDemoRoute(Uri.parse('/'), dedicatedHost: false);
      expect(result.kind, DemoRouteKind.passthrough);
      expect(result.canonicalPath, isNull);
    });

    test('dedicated host with preset=maker', () {
      final result = resolveDemoRoute(Uri.parse('/?preset=maker'), dedicatedHost: true);
      expect(result.kind, DemoRouteKind.passthrough);
      expect(result.canonicalPath, isNull);
    });
  });
}
