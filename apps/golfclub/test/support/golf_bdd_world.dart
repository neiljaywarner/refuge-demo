import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:golfclub/src/golf_club_app.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:refuge_core/refuge_core.dart';

/// Deterministic Cedar Hollow fixture for BDD and Patrol widget journeys.
final class GolfBddWorld {
  GolfBddWorld._();

  /// Shared world reset by each Given step.
  static final instance = GolfBddWorld._();

  late MockClient _http;
  var _offline = false;
  var _signedUp = false;

  /// Prepares a live or offline mock club API.
  void reset({required bool offline}) {
    _offline = offline;
    _signedUp = false;
    _http = MockClient((request) async {
      if (_offline) return http.Response('down', 503);
      if (request.method == 'POST' && request.url.path.endsWith('cedar-0750/signup')) {
        _signedUp = true;
        return http.Response(jsonEncode({'ok': true, 'count': 1}), 200);
      }
      return http.Response(
        jsonEncode({
          'club': 'cedar-hollow',
          'slots': [
            _slot(
              id: 'cedar-0750',
              label: '7:50 AM',
              signups: _signedUp
                  ? [
                      {
                        'clientId': 'guest-test-1',
                        'displayName': 'Alex M.',
                        'createdAt': '2026-11-28T13:00:00Z',
                      },
                    ]
                  : const [],
            ),
          ],
        }),
        200,
      );
    });
  }

  /// Marks the mock API healthy again after an offline Given.
  void comeBackOnline() => _offline = false;

  /// Pumps [GolfClubApp] against the current mock client.
  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      GolfClubApp(
        client: ClubApiClient(baseUrl: 'https://demo.refugesite.com', httpClient: _http),
        guest: const ClubGuest(clientId: 'guest-test-1', displayName: 'Alex M.'),
        pollInterval: .zero,
        clock: () => DateTime.utc(2026, 12, 10, 19),
      ),
    );
    await tester.pumpAndSettle();
  }
}

Map<String, dynamic> _slot({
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
