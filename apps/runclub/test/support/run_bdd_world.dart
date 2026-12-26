import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:refuge_core/refuge_core.dart';
import 'package:runclub/src/run_club_app.dart';

/// Deterministic Lakeside fixture for BDD and Patrol widget journeys.
final class RunBddWorld {
  RunBddWorld._();

  /// Shared world reset by each Given step.
  static final instance = RunBddWorld._();

  late MockClient _http;
  var _offline = false;
  var _steadyJoined = false;

  /// Prepares a live or offline mock club API.
  void reset({required bool offline}) {
    _offline = offline;
    _steadyJoined = false;
    _http = MockClient((request) async {
      if (_offline) return http.Response('down', 503);
      final path = request.url.path;
      if (request.method == 'POST' && path.endsWith('lakeside-tue-steady/signup')) {
        _steadyJoined = true;
        return http.Response(jsonEncode({'ok': true, 'count': 1}), 200);
      }
      if (request.method == 'GET' && path.contains('lakeside-tuesday')) {
        return http.Response(
          jsonEncode({
            'club': 'lakeside-tuesday',
            'slots': [
              _slot(
                id: 'lakeside-tue-easy',
                club: 'lakeside-tuesday',
                label: 'Easy · 11:00+ /mi',
                signups: const [],
              ),
              _slot(
                id: 'lakeside-tue-steady',
                club: 'lakeside-tuesday',
                label: 'Steady · 9:30 /mi',
                signups: _steadyJoined
                    ? [
                        {
                          'clientId': 'run-guest-1',
                          'displayName': 'Jordan P.',
                          'createdAt': '2026-12-01T12:00:00Z',
                        },
                      ]
                    : [
                        {'displayName': 'Sam R.', 'createdAt': '2026-12-01T12:00:00Z'},
                      ],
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
              _slot(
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
              _slot(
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
      return http.Response('unexpected', 500);
    });
  }

  /// Marks the mock API healthy again after an offline Given.
  void comeBackOnline() => _offline = false;

  /// Pumps [RunClubApp] against the current mock client.
  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      RunClubApp(
        client: ClubApiClient(baseUrl: 'https://demo.refugesite.com', httpClient: _http),
        guest: const RunClubGuest(clientId: 'run-guest-1', displayName: 'Jordan P.'),
        pollInterval: .zero,
        clock: () => DateTime.utc(2026, 12, 10, 19, 20),
      ),
    );
    await tester.pumpAndSettle();
  }
}

Map<String, dynamic> _slot({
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
