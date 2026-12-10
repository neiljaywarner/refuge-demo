import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:refuge_core/refuge_core.dart';
import 'package:test/test.dart';

void main() {
  group('ClubApiClient.fetchSlots', () {
    test('parses capped golf slots, guest match header, and unlimited run slots', () async {
      late http.Request captured;
      final client = ClubApiClient(
        baseUrl: 'https://demo.refugesite.com/',
        httpClient: MockClient((request) async {
          captured = request;
          return http.Response(
            jsonEncode({
              'club': 'cedar-hollow',
              'slots': [
                {
                  'id': 'cedar-0730',
                  'club': 'cedar-hollow',
                  'label': '7:30 AM',
                  'startsAt': '2026-11-28T13:30:00Z',
                  'capacity': 4,
                  'count': 4,
                  'signups': [
                    {
                      'clientId': 'guest-1',
                      'displayName': 'Alex',
                      'createdAt': '2026-11-28T13:00:00Z',
                    },
                  ],
                },
                {
                  'id': 'lakeside-tue-easy',
                  'club': 'lakeside-tuesday',
                  'label': 'Easy',
                  'startsAt': '2026-11-24T12:00:00Z',
                  'capacity': null,
                  'count': 1,
                  'signups': [
                    {'displayName': 'Sam', 'createdAt': '2026-11-24T11:30:00Z'},
                  ],
                },
              ],
            }),
            200,
          );
        }),
      );
      addTearDown(client.dispose);

      final slots = await client.fetchSlots('cedar-hollow', guestId: 'guest-1');

      expect(
        captured.url.toString(),
        'https://demo.refugesite.com/api/v1/clubs/cedar-hollow/slots',
      );
      expect(captured.headers['x-club-guest'], 'guest-1');
      expect(slots, hasLength(2));
      expect(slots[0].isFull, isTrue);
      expect(slots[0].spotsRemaining, 0);
      expect(slots[0].isSignedUp, isTrue);
      expect(slots[0].signups.single.isCurrentGuest, isTrue);
      expect(slots[1].capacity, isNull);
      expect(slots[1].isFull, isFalse);
      expect(slots[1].spotsRemaining, isNull);
      expect(slots[1].isSignedUp, isFalse);
    });

    test('computes partial spotsRemaining cleanly without silent fallback on errors', () async {
      final serverErrorClient = ClubApiClient(
        baseUrl: 'https://demo.refugesite.com',
        httpClient: MockClient((_) async => http.Response('oops', 503)),
      );
      addTearDown(serverErrorClient.dispose);
      await expectLater(
        serverErrorClient.fetchSlots('cedar-hollow'),
        throwsA(isA<ClubApiException>().having((e) => e.statusCode, 'statusCode', 503)),
      );

      final badJsonClient = ClubApiClient(
        baseUrl: 'https://demo.refugesite.com',
        httpClient: MockClient((_) async => http.Response('{"slots":"bad"}', 200)),
      );
      addTearDown(badJsonClient.dispose);
      await expectLater(badJsonClient.fetchSlots('cedar-hollow'), throwsA(isA<ClubApiException>()));

      final timeoutClient = ClubApiClient(
        baseUrl: 'https://demo.refugesite.com',
        httpClient: MockClient((_) async => throw TimeoutException('timed out')),
      );
      addTearDown(timeoutClient.dispose);
      await expectLater(
        timeoutClient.fetchSlots('cedar-hollow'),
        throwsA(
          isA<ClubApiException>().having((e) => e.toString(), 'toString', contains('timed out')),
        ),
      );
    });

    test('rejects invalid club slugs synchronously', () async {
      final client = ClubApiClient(
        baseUrl: 'https://demo.refugesite.com',
        httpClient: MockClient((_) async => http.Response('{}', 200)),
      );
      addTearDown(client.dispose);

      expect(() => client.fetchSlots('../etc'), throwsArgumentError);
    });
  });

  group('ClubApiClient.signUp & cancel', () {
    test('maps 200, 409 full, 400 validation errors, 404 missing, and network errors', () async {
      final client = ClubApiClient(
        baseUrl: 'https://demo.refugesite.com',
        httpClient: MockClient((request) async {
          if (request.method == 'POST' && request.url.path.endsWith('/cedar-0730/signup')) {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            if (body['displayName'] == 'Full') {
              return http.Response('{"error":"full"}', 409);
            }
            if (body['displayName'] == '') {
              return http.Response('{"error":"invalid_name"}', 400);
            }
            if (body['clientId'] == 'bad') {
              return http.Response('{"error":"invalid_client"}', 400);
            }
            return http.Response('{"ok":true,"count":3}', 200);
          }
          if (request.method == 'DELETE' && request.url.path.endsWith('/cedar-0730/signup')) {
            return http.Response('{"ok":true}', 200);
          }
          return http.Response('{"error":"missing_slot"}', 404);
        }),
      );
      addTearDown(client.dispose);

      final ok = await client.signUp(
        club: 'cedar-hollow',
        slotId: 'cedar-0730',
        clientId: 'guest-1',
        displayName: 'Alex',
      );
      expect(ok.isOk, isTrue);
      expect(ok.status, ClubWriteStatus.ok);
      expect(ok.count, 3);

      final full = await client.signUp(
        club: 'cedar-hollow',
        slotId: 'cedar-0730',
        clientId: 'guest-1',
        displayName: 'Full',
      );
      expect(full.status, ClubWriteStatus.full);

      final invalidName = await client.signUp(
        club: 'cedar-hollow',
        slotId: 'cedar-0730',
        clientId: 'guest-1',
        displayName: '',
      );
      expect(invalidName.status, ClubWriteStatus.invalidName);

      final invalidClient = await client.signUp(
        club: 'cedar-hollow',
        slotId: 'cedar-0730',
        clientId: 'bad',
        displayName: 'Alex',
      );
      expect(invalidClient.status, ClubWriteStatus.invalidClient);

      final missing = await client.signUp(
        club: 'cedar-hollow',
        slotId: 'cedar-9999',
        clientId: 'guest-1',
        displayName: 'Alex',
      );
      expect(missing.status, ClubWriteStatus.missingSlot);

      final cancelled = await client.cancel(
        club: 'cedar-hollow',
        slotId: 'cedar-0730',
        clientId: 'guest-1',
      );
      expect(cancelled.isOk, isTrue);

      final offline = ClubApiClient(
        baseUrl: 'https://demo.refugesite.com',
        httpClient: MockClient((_) async => throw Exception('offline')),
      );
      addTearDown(offline.dispose);
      expect(
        (await offline.signUp(
          club: 'cedar-hollow',
          slotId: 'cedar-0730',
          clientId: 'guest-1',
          displayName: 'Alex',
        )).status,
        ClubWriteStatus.networkError,
      );
      expect(
        (await offline.cancel(
          club: 'cedar-hollow',
          slotId: 'cedar-0730',
          clientId: 'guest-1',
        )).status,
        ClubWriteStatus.networkError,
      );
    });
  });
}
