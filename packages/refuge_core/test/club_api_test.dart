import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:refuge_core/refuge_core.dart';
import 'package:test/test.dart';

Map<String, Object?> slotJson({
  required String id,
  required String label,
  int? capacity = 4,
  List<Map<String, Object?>> signups = const [],
}) {
  return {
    'id': id,
    'club': 'cedar-hollow',
    'label': label,
    'startsAt': '2026-11-28T13:50:00.000Z',
    'capacity': capacity,
    'count': signups.length,
    'signups': signups,
  };
}

Map<String, Object?> signupJson(String clientId, String displayName) {
  return {
    'clientId': clientId,
    'displayName': displayName,
    'createdAt': '2026-11-28T14:00:00.000Z',
  };
}

void main() {
  test('parses a slot, its signups, and an unlimited capacity', () {
    final slot = ClubSlot.fromJson(
      slotJson(
        id: 'open-1',
        label: 'Easy',
        capacity: null,
        signups: [signupJson('golf-1', 'Guest Birch')],
      ),
    );

    expect(slot.id, 'open-1');
    expect(slot.club, 'cedar-hollow');
    expect(slot.label, 'Easy');
    expect(slot.capacity, isNull);
    expect(slot.isFull, isFalse);
    expect(slot.count, 1);
    expect(slot.signups.single.clientId, 'golf-1');
    expect(slot.signups.single.displayName, 'Guest Birch');
    expect(slot.startsAt, DateTime.utc(2026, 11, 28, 13, 50));
  });

  test('a slot at its capacity is full', () {
    final slot = ClubSlot.fromJson(
      slotJson(
        id: 'cedar-0730',
        label: '7:30 AM',
        signups: [for (var i = 0; i < 4; i++) signupJson('g$i', 'Guest $i')],
      ),
    );

    expect(slot.count, 4);
    expect(slot.isFull, isTrue);
  });

  group('ClubApiClient', () {
    test('fetchSlots reads the club sheet', () async {
      final client = ClubApiClient(
        baseUrl: 'https://demo.refugesite.com/',
        httpClient: MockClient((request) async {
          expect(request.method, 'GET');
          expect(
            request.url.toString(),
            'https://demo.refugesite.com/api/v1/clubs/cedar-hollow/slots',
          );
          return http.Response(
            jsonEncode({
              'club': 'cedar-hollow',
              'slots': [slotJson(id: 'cedar-0750', label: '7:50 AM')],
            }),
            200,
          );
        }),
      );

      final slots = await client.fetchSlots('cedar-hollow');
      expect(slots.single.label, '7:50 AM');
      expect(slots.single.count, 0);
      client.dispose();
    });

    test('signUp posts the guest and returns ok', () async {
      final client = ClubApiClient(
        baseUrl: 'https://demo.refugesite.com',
        httpClient: MockClient((request) async {
          expect(request.method, 'POST');
          expect(
            request.url.path,
            '/api/v1/clubs/cedar-hollow/slots/cedar-0750/signup',
          );
          expect(request.headers['content-type'], contains('application/json'));
          expect(jsonDecode(request.body), {
            'clientId': 'golf-1',
            'displayName': 'Guest Birch',
          });
          return http.Response(jsonEncode({'ok': true, 'count': 1}), 200);
        }),
      );

      final result = await client.signUp(
        club: 'cedar-hollow',
        slotId: 'cedar-0750',
        clientId: 'golf-1',
        displayName: 'Guest Birch',
      );
      expect(result.isFull, isFalse);
      client.dispose();
    });

    test(
      'signUp returns full when the server says the tee time filled up',
      () async {
        final client = ClubApiClient(
          baseUrl: 'https://demo.refugesite.com',
          httpClient: MockClient(
            (_) async => http.Response(jsonEncode({'error': 'full'}), 409),
          ),
        );

        final result = await client.signUp(
          club: 'cedar-hollow',
          slotId: 'cedar-0750',
          clientId: 'golf-1',
          displayName: 'Guest Birch',
        );
        expect(result.isFull, isTrue);
        client.dispose();
      },
    );

    test('signUp throws when the server rejects the name', () async {
      final client = ClubApiClient(
        baseUrl: 'https://demo.refugesite.com',
        httpClient: MockClient(
          (_) async =>
              http.Response(jsonEncode({'error': 'invalid_name'}), 400),
        ),
      );

      expect(
        client.signUp(
          club: 'cedar-hollow',
          slotId: 'cedar-0750',
          clientId: 'golf-1',
          displayName: '',
        ),
        throwsA(isA<ClubApiException>()),
      );
      client.dispose();
    });

    test('cancel deletes the guest signup', () async {
      final client = ClubApiClient(
        baseUrl: 'https://demo.refugesite.com',
        httpClient: MockClient((request) async {
          expect(request.method, 'DELETE');
          expect(
            request.url.path,
            '/api/v1/clubs/cedar-hollow/slots/cedar-0750/signup',
          );
          expect(jsonDecode(request.body), {'clientId': 'golf-1'});
          return http.Response(jsonEncode({'ok': true}), 200);
        }),
      );

      await client.cancel(
        club: 'cedar-hollow',
        slotId: 'cedar-0750',
        clientId: 'golf-1',
      );
      client.dispose();
    });
  });
}
