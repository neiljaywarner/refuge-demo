import 'dart:convert';

// Match the workspace Flutter SDK import on older Flutter releases.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:refuge_core/refuge_core.dart';
import 'package:runclub/src/run_club_app.dart';

Map<String, dynamic> _paceSlotJson({
  required String id,
  required String club,
  required String label,
  required List<Map<String, dynamic>> signups,
}) => {
  'id': id,
  'club': club,
  'label': label,
  'startsAt': '2026-12-01T12:00:00Z',
  'capacity': null,
  'count': signups.length,
  'signups': signups,
};

Map<String, dynamic> _rsvp(String displayName, {String? clientId}) => {
  'clientId': ?clientId,
  'displayName': displayName,
  'createdAt': '2026-12-01T12:00:00Z',
};

void main() {
  const guest = RunClubGuest(clientId: 'run-guest-1', displayName: 'Jordan P.');

  testWidgets(
    'loads 3 runs, normalizes pace label, shows Be the first, and handles RSVP/cancel (#83, #99)',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      var steadyJoined = false;
      final mock = MockClient((request) async {
        final path = request.url.path;
        if (request.method == 'GET' && path.contains('lakeside-tuesday')) {
          return http.Response(
            jsonEncode({
              'club': 'lakeside-tuesday',
              'slots': [
                _paceSlotJson(
                  id: 'lakeside-tue-easy',
                  club: 'lakeside-tuesday',
                  label: 'Easy · 11:00+ /mi',
                  signups: const [],
                ),
                _paceSlotJson(
                  id: 'lakeside-tue-steady',
                  club: 'lakeside-tuesday',
                  label: 'Steady · 9:30 /mi',
                  signups: steadyJoined
                      ? [_rsvp('Jordan P.', clientId: 'run-guest-1')]
                      : [_rsvp('Sam R.')],
                ),
              ],
            }),
            200,
          );
        }
        if (request.method == 'GET' && path.contains('lakeside-thursday')) {
          return http.Response(
            jsonEncode({
              'club': 'lakeside-thursday',
              'slots': [
                _paceSlotJson(
                  id: 'lakeside-thu-easy',
                  club: 'lakeside-thursday',
                  label: 'Easy · 11:00 /mi',
                  signups: const [],
                ),
              ],
            }),
            200,
          );
        }
        if (request.method == 'GET' && path.contains('lakeside-saturday')) {
          return http.Response(
            jsonEncode({
              'club': 'lakeside-saturday',
              'slots': [
                _paceSlotJson(
                  id: 'lakeside-sat-fast',
                  club: 'lakeside-saturday',
                  label: 'Fast · 8:00 /mi',
                  signups: const [],
                ),
              ],
            }),
            200,
          );
        }
        if (request.method == 'POST' && path.endsWith('lakeside-tue-steady/signup')) {
          steadyJoined = true;
          return http.Response(jsonEncode({'ok': true, 'count': 1}), 200);
        }
        if (request.method == 'DELETE') {
          steadyJoined = false;
          return http.Response(jsonEncode({'ok': true, 'count': 0}), 200);
        }
        return http.Response('unexpected', 500);
      });

      await tester.pumpWidget(
        RunClubApp(
          client: ClubApiClient(baseUrl: 'https://demo.refugesite.com', httpClient: mock),
          guest: guest,
          pollInterval: .zero,
          clock: () => DateTime.utc(2026, 12, 10, 19, 20, 0),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Live: shared with everyone'), findsOneWidget);
      expect(find.text('Be the first'), findsWidgets);
      expect(find.text('Easy · 11:00+ /mi'), findsNWidgets(2));
      expect(find.text('Easy · 11:00 /mi'), findsNothing);
      expect(find.text('1 going · Sam R.'), findsOneWidget);

      await tester.drag(find.byType(ListView), const Offset(0, -300));
      await tester.pumpAndSettle();
      await tester.tap(find.text("I'm in").at(1));
      await tester.pumpAndSettle();
      expect(find.text('Going'), findsOneWidget);
      expect(find.text('1 going · Jordan P. (You)'), findsOneWidget);

      await tester.tap(find.text('Going'));
      await tester.pumpAndSettle();
      expect(find.text('Going'), findsNothing);
    },
  );

  testWidgets(
    'constrains desktop width, shows EmptyStateCard offline, and greyed stale state on write failure (#87, #99, #100)',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      var down = true;
      var writeDown = false;
      final mock = MockClient((request) async {
        if (down) return http.Response('down', 503);
        if (request.method == 'POST') {
          if (writeDown) return http.Response('down', 503);
          return http.Response(jsonEncode({'ok': true, 'count': 1}), 200);
        }
        return http.Response(
          jsonEncode({
            'club': 'lakeside-tuesday',
            'slots': [
              _paceSlotJson(
                id: 'lakeside-tue-easy',
                club: 'lakeside-tuesday',
                label: 'Easy · 11:00+ /mi',
                signups: const [],
              ),
            ],
          }),
          200,
        );
      });

      await tester.pumpWidget(
        RunClubApp(
          client: ClubApiClient(baseUrl: 'https://demo.refugesite.com', httpClient: mock),
          guest: guest,
          pollInterval: .zero,
          clock: () => DateTime.utc(2026, 12, 10, 19, 25, 0),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text("Can't reach the run schedule"), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Retry'), findsOneWidget);

      down = false;
      await tester.tap(find.widgetWithText(FilledButton, 'Retry'));
      await tester.pumpAndSettle();
      expect(find.text('Live: shared with everyone'), findsOneWidget);
      final boxes = tester.widgetList<ConstrainedBox>(find.byType(ConstrainedBox));
      expect(boxes.any((b) => b.constraints.maxWidth == 680), isTrue);

      writeDown = true;
      await tester.tap(find.text("I'm in").first);
      await tester.pumpAndSettle();
      expect(find.text("Couldn't save, check your connection"), findsOneWidget);
      expect(find.text("Can't reach the server, retrying"), findsOneWidget);
      expect(find.text('Going'), findsNothing);
      expect(tester.widget<Opacity>(find.byType(Opacity)).opacity, lessThan(1.0));
    },
  );
}
