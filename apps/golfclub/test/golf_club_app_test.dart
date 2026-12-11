import 'dart:convert';

// Match the workspace Flutter SDK import on older Flutter releases.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golfclub/src/golf_club_app.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:refuge_core/refuge_core.dart';

Map<String, dynamic> _slotJson({
  required String id,
  required String label,
  required List<Map<String, dynamic>> signups,
}) => {
  'id': id,
  'club': 'cedar-hollow',
  'label': label,
  'startsAt': '2026-11-28T13:30:00Z',
  'capacity': 4,
  'count': signups.length,
  'signups': signups,
};

Map<String, dynamic> _signup(String displayName, {String? clientId}) => {
  'clientId': ?clientId,
  'displayName': displayName,
  'createdAt': '2026-11-28T13:00:00Z',
};

void main() {
  const guest = ClubGuest(clientId: 'guest-test-1', displayName: 'Alex M.');

  testWidgets('shows dated heading, live chip, restored signup, and single Full badge (#97, #98)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    String? seenGuestHeader;
    final mock = MockClient((request) async {
      seenGuestHeader = request.headers['x-club-guest'];
      return http.Response(
        jsonEncode({
          'club': 'cedar-hollow',
          'slots': [
            _slotJson(
              id: 'cedar-0730',
              label: '7:30 AM',
              signups: [
                _signup('Sam R.'),
                _signup('Dana K.'),
                _signup('Lee M.'),
                _signup('Pat O.'),
              ],
            ),
            _slotJson(
              id: 'cedar-0740',
              label: '7:40 AM',
              signups: [_signup('Alex M.', clientId: 'guest-test-1')],
            ),
            _slotJson(id: 'cedar-0750', label: '7:50 AM', signups: const []),
          ],
        }),
        200,
      );
    });

    await tester.pumpWidget(
      GolfClubApp(
        client: ClubApiClient(baseUrl: 'https://demo.refugesite.com', httpClient: mock),
        guest: guest,
        pollInterval: .zero,
        clock: () => DateTime.utc(2026, 12, 10, 19, 0, 0),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(seenGuestHeader, 'guest-test-1');
    expect(find.text('Saturday league tee sheet, Nov 28'), findsOneWidget);
    expect(find.text('Live: shared with everyone'), findsOneWidget);
    expect(find.text('Signed up'), findsOneWidget);
    expect(find.text('Sign up'), findsOneWidget);
    expect(find.text('Full'), findsOneWidget);

    final fullAvatar = tester.widget<CircleAvatar>(
      find.ancestor(of: find.text('4/4'), matching: find.byType(CircleAvatar)),
    );
    final openAvatar = tester.widget<CircleAvatar>(
      find.ancestor(of: find.text('0/4'), matching: find.byType(CircleAvatar)),
    );
    expect(fullAvatar.backgroundColor, isNot(openAvatar.backgroundColor));
  });

  testWidgets('handles 409 full conflict banner/snackbar, sign up, and cancel cleanly (#97)', (
    tester,
  ) async {
    var postCount = 0;
    var signedUp750 = false;
    final mock = MockClient((request) async {
      if (request.method == 'GET') {
        return http.Response(
          jsonEncode({
            'club': 'cedar-hollow',
            'slots': [
              _slotJson(
                id: 'cedar-0750',
                label: '7:50 AM',
                signups: signedUp750 ? [_signup('Alex M.', clientId: 'guest-test-1')] : const [],
              ),
              _slotJson(
                id: 'cedar-0820',
                label: '8:20 AM',
                signups: postCount == 0
                    ? const []
                    : [_signup('A'), _signup('B'), _signup('C'), _signup('D')],
              ),
            ],
          }),
          200,
        );
      }
      if (request.method == 'POST' && request.url.path.endsWith('cedar-0820/signup')) {
        postCount += 1;
        return http.Response(jsonEncode({'error': 'full'}), 409);
      }
      if (request.method == 'POST' && request.url.path.endsWith('cedar-0750/signup')) {
        signedUp750 = true;
        return http.Response(jsonEncode({'ok': true, 'count': 1}), 200);
      }
      if (request.method == 'DELETE') {
        signedUp750 = false;
        return http.Response(jsonEncode({'ok': true, 'count': 0}), 200);
      }
      return http.Response('unexpected', 500);
    });

    await tester.pumpWidget(
      GolfClubApp(
        client: ClubApiClient(baseUrl: 'https://demo.refugesite.com', httpClient: mock),
        guest: guest,
        pollInterval: .zero,
      ),
    );
    await tester.pumpAndSettle();

    // Tap 8:20 AM Sign up -> 409 conflict
    await tester.tap(find.text('Sign up').last);
    await tester.pumpAndSettle();
    expect(find.text('That tee time just filled up.'), findsWidgets);
    expect(find.text('Full'), findsOneWidget);

    // Sign up for 7:50 AM and cancel
    await tester.tap(find.text('Sign up').first);
    await tester.pumpAndSettle();
    expect(find.text('Signed up'), findsOneWidget);

    await tester.tap(find.text('Signed up'));
    await tester.pumpAndSettle();
    expect(find.text('Signed up'), findsNothing);
  });

  testWidgets(
    'shows EmptyStateCard on initial failure and greyed stale state on later failure (#87, #100)',
    (tester) async {
      var shouldFail = true;
      var writeShouldFail = false;
      final mock = MockClient((request) async {
        if (shouldFail) return http.Response('down', 503);
        if (request.method == 'POST') {
          if (writeShouldFail) return http.Response('down', 503);
          return http.Response(jsonEncode({'ok': true, 'count': 1}), 200);
        }
        return http.Response(
          jsonEncode({
            'club': 'cedar-hollow',
            'slots': [_slotJson(id: 'cedar-0750', label: '7:50 AM', signups: const [])],
          }),
          200,
        );
      });

      await tester.pumpWidget(
        GolfClubApp(
          client: ClubApiClient(baseUrl: 'https://demo.refugesite.com', httpClient: mock),
          guest: guest,
          pollInterval: .zero,
          clock: () => DateTime.utc(2026, 12, 10, 19, 15, 0),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text("Can't reach the tee sheet"), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Retry'), findsOneWidget);

      shouldFail = false;
      await tester.tap(find.widgetWithText(FilledButton, 'Retry'));
      await tester.pumpAndSettle();
      expect(find.text('Live: shared with everyone'), findsOneWidget);
      expect(find.text('7:50 AM'), findsOneWidget);

      // Subsequent network failure on signUp keeps slots greyed out and does not flip button
      writeShouldFail = true;
      await tester.tap(find.text('Sign up'));
      await tester.pumpAndSettle();
      expect(find.text("Couldn't save, check your connection"), findsOneWidget);
      expect(find.text("Can't reach the server, retrying"), findsOneWidget);
      expect(find.text('Sign up'), findsOneWidget);
      expect(find.text('Signed up'), findsNothing);
      final staleOpacity = tester.widget<Opacity>(find.byType(Opacity));
      expect(staleOpacity.opacity, lessThan(1.0));
    },
  );
}
