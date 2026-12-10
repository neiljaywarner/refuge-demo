import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:refuge_core/refuge_core.dart';
import 'package:test/test.dart';

void main() {
  group('ClubApiClient.fetchSlots', () {
    test('parses capped and unlimited slots plus guest match header cleanly', () async {
      late http.Request captured;
      final client = ClubApiClient(
        baseUrl: 'https://demo.refugesite.com/',
        httpClient: MockClient((request) async {
          captured = request;
          return http.Response(
            jsonEncode({
              'club': 'club-a',
              'slots': [
                {
                  'id': 'slot-a1',
                  'club': 'club-a',
                  'label': 'Session A1',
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
                  'id': 'slot-b1',
                  'club': 'club-b',
                  'label': 'Session B1',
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

      final slots = await client.fetchSlots('club-a', guestId: 'guest-1');

      expect(captured.url.toString(), 'https://demo.refugesite.com/api/v1/clubs/club-a/slots');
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

    test('throws ClubApiException without silent fallback on error or bad JSON', () async {
      final serverErrorClient = ClubApiClient(
        baseUrl: 'https://demo.refugesite.com',
        httpClient: MockClient((_) async => http.Response('oops', 503)),
      );
      addTearDown(serverErrorClient.dispose);
      await expectLater(
        serverErrorClient.fetchSlots('club-a'),
        throwsA(isA<ClubApiException>().having((e) => e.statusCode, 'statusCode', 503)),
      );

      final badJsonClient = ClubApiClient(
        baseUrl: 'https://demo.refugesite.com',
        httpClient: MockClient((_) async => http.Response('{"slots":"bad"}', 200)),
      );
      addTearDown(badJsonClient.dispose);
      await expectLater(badJsonClient.fetchSlots('club-a'), throwsA(isA<ClubApiException>()));

      final timeoutClient = ClubApiClient(
        baseUrl: 'https://demo.refugesite.com',
        httpClient: MockClient((_) async => throw TimeoutException('timed out')),
      );
      addTearDown(timeoutClient.dispose);
      await expectLater(
        timeoutClient.fetchSlots('club-a'),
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
          if (request.method == 'POST' && request.url.path.endsWith('/slot-a1/signup')) {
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
          if (request.method == 'DELETE' && request.url.path.endsWith('/slot-a1/signup')) {
            return http.Response('{"ok":true}', 200);
          }
          return http.Response('{"error":"missing_slot"}', 404);
        }),
      );
      addTearDown(client.dispose);

      final ok = await client.signUp(
        club: 'club-a',
        slotId: 'slot-a1',
        clientId: 'guest-1',
        displayName: 'Alex',
      );
      expect(ok.isOk, isTrue);
      expect(ok.status, ClubWriteStatus.ok);
      expect(ok.count, 3);

      final full = await client.signUp(
        club: 'club-a',
        slotId: 'slot-a1',
        clientId: 'guest-1',
        displayName: 'Full',
      );
      expect(full.status, ClubWriteStatus.full);

      final invalidName = await client.signUp(
        club: 'club-a',
        slotId: 'slot-a1',
        clientId: 'guest-1',
        displayName: '',
      );
      expect(invalidName.status, ClubWriteStatus.invalidName);

      final invalidClient = await client.signUp(
        club: 'club-a',
        slotId: 'slot-a1',
        clientId: 'bad',
        displayName: 'Alex',
      );
      expect(invalidClient.status, ClubWriteStatus.invalidClient);

      final missing = await client.signUp(
        club: 'club-a',
        slotId: 'slot-missing',
        clientId: 'guest-1',
        displayName: 'Alex',
      );
      expect(missing.status, ClubWriteStatus.missingSlot);

      final cancelled = await client.cancel(club: 'club-a', slotId: 'slot-a1', clientId: 'guest-1');
      expect(cancelled.isOk, isTrue);
      expect(cancelled.count, isNull);

      final offline = ClubApiClient(
        baseUrl: 'https://demo.refugesite.com',
        httpClient: MockClient((_) async => throw Exception('offline')),
      );
      addTearDown(offline.dispose);
      expect(
        (await offline.signUp(
          club: 'club-a',
          slotId: 'slot-a1',
          clientId: 'guest-1',
          displayName: 'Alex',
        )).status,
        ClubWriteStatus.networkError,
      );
      expect(
        (await offline.cancel(club: 'club-a', slotId: 'slot-a1', clientId: 'guest-1')).status,
        ClubWriteStatus.networkError,
      );
    });

    test('rejects malformed or HTML 200 responses as networkError', () async {
      final htmlClient = ClubApiClient(
        baseUrl: 'https://demo.refugesite.com',
        httpClient: MockClient((_) async => http.Response('<html>Bad Gateway</html>', 200)),
      );
      addTearDown(htmlClient.dispose);

      expect(
        (await htmlClient.signUp(
          club: 'club-a',
          slotId: 'slot-a1',
          clientId: 'guest-1',
          displayName: 'Alex',
        )).status,
        ClubWriteStatus.networkError,
      );
      expect(
        (await htmlClient.cancel(club: 'club-a', slotId: 'slot-a1', clientId: 'guest-1')).status,
        ClubWriteStatus.networkError,
      );

      final unacknowledgedClient = ClubApiClient(
        baseUrl: 'https://demo.refugesite.com',
        httpClient: MockClient((_) async => http.Response('{}', 200)),
      );
      addTearDown(unacknowledgedClient.dispose);

      expect(
        (await unacknowledgedClient.signUp(
          club: 'club-a',
          slotId: 'slot-a1',
          clientId: 'guest-1',
          displayName: 'Alex',
        )).status,
        ClubWriteStatus.networkError,
      );
    });
  });
}
