import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golfclub/src/tee_sheet.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:patrol_finders/patrol_finders.dart';
import 'package:refuge_core/refuge_core.dart';

void main() {
  patrolWidgetTest('Scenario: Sheet shows the Saturday tee times', ($) async {
    final api = scriptedApi(slots: [openSlot('cedar-0750', '7:50 AM')]);
    await pumpSheet($, api);

    expect($('Cedar Hollow Golf Club'), findsOneWidget);
    expect($('7:50 AM'), findsOneWidget);
    expect($('0/4'), findsOneWidget);
    expect(find.textContaining('real shared data'), findsOneWidget);
    expect(find.textContaining('resets nightly'), findsOneWidget);
    expect(find.textContaining('fake data'), findsNothing);
    expect(find.textContaining('stay on this screen only'), findsNothing);
  });

  patrolWidgetTest('Scenario: A guest can take an open tee time', ($) async {
    final api = scriptedApi(
      slots: [openSlot('cedar-0750', '7:50 AM')],
      onSignUp: (slots) {
        slots[0] = takenSlot('cedar-0750', '7:50 AM');
        return null;
      },
    );
    await pumpSheet($, api);
    await $(find.byKey(const ValueKey('signup-cedar-0750'))).tap();

    expect($('Signed up'), findsOneWidget);
    expect($('Guest Birch'), findsOneWidget);
    expect($('1/4'), findsOneWidget);
  });

  patrolWidgetTest(
    'Scenario: A full tee time tells the guest it just filled up',
    ($) async {
      final api = scriptedApi(
        slots: [openSlot('cedar-0750', '7:50 AM')],
        onSignUp: (_) => 409,
      );
      await pumpSheet($, api);
      await $(find.byKey(const ValueKey('signup-cedar-0750'))).tap();

      expect($('That tee time just filled up.'), findsOneWidget);
      expect($('Signed up'), findsNothing);
    },
  );

  patrolWidgetTest('Scenario: Cancel gives the spot back', ($) async {
    final api = scriptedApi(
      slots: [takenSlot('cedar-0750', '7:50 AM')],
      onCancel: (slots) {
        slots[0] = openSlot('cedar-0750', '7:50 AM');
      },
    );
    await pumpSheet($, api);

    expect($('Signed up'), findsOneWidget);
    await $(find.byKey(const ValueKey('signup-cedar-0750'))).tap();
    expect($('Sign up'), findsOneWidget);
    expect($('Guest Birch'), findsNothing);
    expect($('0/4'), findsOneWidget);
  });
}

Future<void> pumpSheet(PatrolTester $, ClubApiClient api) {
  return $.pumpWidgetAndSettle(
    GolfClubApp(
      api: api,
      guest: MemoryGuestStore()
        ..write(golfClientIdKey, 'golf-test')
        ..write(golfDisplayNameKey, 'Guest Birch'),
      pollInterval: null,
    ),
  );
}

Map<String, Object?> openSlot(String id, String label) {
  return {
    'id': id,
    'club': 'cedar-hollow',
    'label': label,
    'startsAt': '2026-11-28T13:50:00.000Z',
    'capacity': 4,
    'count': 0,
    'signups': <Object?>[],
  };
}

Map<String, Object?> takenSlot(String id, String label) {
  return {
    'id': id,
    'club': 'cedar-hollow',
    'label': label,
    'startsAt': '2026-11-28T13:50:00.000Z',
    'capacity': 4,
    'count': 1,
    'signups': [
      {
        'clientId': 'golf-test',
        'displayName': 'Guest Birch',
        'createdAt': '2026-11-28T14:00:00.000Z',
      },
    ],
  };
}

ClubApiClient scriptedApi({
  required List<Map<String, Object?>> slots,
  int? Function(List<Map<String, Object?>> slots)? onSignUp,
  void Function(List<Map<String, Object?>> slots)? onCancel,
}) {
  return ClubApiClient(
    baseUrl: 'https://demo.refugesite.com',
    httpClient: MockClient((request) async {
      if (request.method == 'GET') {
        return http.Response(
          jsonEncode({'club': 'cedar-hollow', 'slots': slots}),
          200,
        );
      }
      if (request.method == 'POST') {
        final status = onSignUp?.call(slots);
        if (status == 409) {
          return http.Response(jsonEncode({'error': 'full'}), 409);
        }
        return http.Response(jsonEncode({'ok': true}), 200);
      }
      onCancel?.call(slots);
      return http.Response(jsonEncode({'ok': true}), 200);
    }),
  );
}
