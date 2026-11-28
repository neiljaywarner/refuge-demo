import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:golfclub/src/tee_sheet.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:refuge_core/refuge_core.dart';

/// Usage: the tee sheet is {'open'}
Future<void> theTeeSheetIs(WidgetTester tester, String mode) async {
  final api = _apiFor(mode);
  await tester.pumpWidget(
    GolfClubApp(
      api: api,
      guest: MemoryGuestStore()
        ..write(golfClientIdKey, 'golf-test')
        ..write(golfDisplayNameKey, 'Guest Birch'),
      pollInterval: null,
    ),
  );
  await tester.pumpAndSettle();
}

ClubApiClient _apiFor(String mode) {
  final slots = <Map<String, Object?>>[_slot(count: 0, names: const [])];
  if (mode == 'three' || mode == 'race') {
    slots[0] = _slot(count: 3, names: const ['Guest 1', 'Guest 2', 'Guest 3']);
  }
  if (mode == 'signed') {
    slots[0] = _slot(count: 1, names: const ['Guest Birch'], mine: true);
  }
  return ClubApiClient(
    baseUrl: 'https://demo.refugesite.com',
    httpClient: MockClient((request) async {
      if (mode == 'offline') {
        throw Exception('offline');
      }
      if (request.method == 'GET') {
        return http.Response(
          jsonEncode({'club': 'cedar-hollow', 'slots': slots}),
          200,
        );
      }
      if (request.method == 'POST') {
        if (mode == 'race') {
          slots[0] = _slot(
            count: 4,
            names: const ['Guest 1', 'Guest 2', 'Guest 3', 'Guest 4'],
          );
          return http.Response(jsonEncode({'error': 'full'}), 409);
        }
        final names = <String>[
          for (final signup in slots[0]['signups']! as List)
            (signup as Map)['displayName'].toString(),
          'Guest Birch',
        ];
        slots[0] = _slot(count: names.length, names: names, mine: true);
        return http.Response(jsonEncode({'ok': true}), 200);
      }
      return http.Response(jsonEncode({'ok': true}), 200);
    }),
  );
}

Map<String, Object?> _slot({
  required int count,
  required List<String> names,
  bool mine = false,
}) {
  return {
    'id': 'cedar-0750',
    'club': 'cedar-hollow',
    'label': '7:50 AM',
    'startsAt': '2026-11-28T13:50:00.000Z',
    'capacity': 4,
    'count': count,
    'signups': [
      for (var i = 0; i < names.length; i++)
        {
          'clientId': names[i] == 'Guest Birch' && mine
              ? 'golf-test'
              : 'other-$i',
          'displayName': names[i],
          'createdAt': '2026-11-28T14:00:00.000Z',
        },
    ],
  };
}
