import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:patrol_finders/patrol_finders.dart';
import 'package:refuge_core/refuge_core.dart';
import 'package:runclub/src/schedule.dart';

void main() {
  patrolWidgetTest('Scenario: Schedule shows the Saturday long run', ($) async {
    final api = scriptedApi(slotsFor: _emptySheet());
    await pumpSchedule($, api);

    expect($('Lakeside Run Club'), findsOneWidget);
    expect($('Saturday 7:00 AM: Long Run'), findsOneWidget);
    expect($('Easy · 11:00+ /mi'), findsWidgets);
    expect($('Live'), findsOneWidget);
    expect(find.textContaining('real shared data'), findsOneWidget);
    expect(find.textContaining('resets nightly'), findsOneWidget);
    expect(find.textContaining('fake data'), findsNothing);
    expect(find.textContaining('stay on this screen only'), findsNothing);
    expect($('0 going'), findsWidgets);
  });

  patrolWidgetTest('Scenario: A guest can RSVP to a pace group', ($) async {
    final api = scriptedApi(
      slotsFor: _emptySheet(),
      onSignUp: (club, slotId, slots) {
        _addSignup(slots, club, slotId, 'run-test', 'Guest Willow');
        return null;
      },
    );
    await pumpSchedule($, api);
    await $(find.byKey(const ValueKey('rsvp-lakeside-sat-easy'))).tap();

    expect($('Going'), findsOneWidget);
    expect($('Guest Willow'), findsOneWidget);
    expect($('1 going'), findsOneWidget);
  });

  patrolWidgetTest('Scenario: Switching pace groups keeps a single RSVP', (
    $,
  ) async {
    final slots = _emptySheet();
    _addSignup(
      slots,
      'lakeside-saturday',
      'lakeside-sat-easy',
      'run-test',
      'Guest Willow',
    );
    final api = scriptedApi(
      slotsFor: slots,
      onSignUp: (club, slotId, current) {
        _moveSignup(current, club, slotId, 'run-test', 'Guest Willow');
        return null;
      },
    );
    await pumpSchedule($, api);

    expect(find.text('Going'), findsOneWidget);
    await $(find.byKey(const ValueKey('rsvp-lakeside-sat-steady'))).tap();

    expect(
      find.descendant(
        of: find.byKey(const ValueKey('rsvp-lakeside-sat-easy')),
        matching: find.text("I'm in"),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('rsvp-lakeside-sat-steady')),
        matching: find.text('Going'),
      ),
      findsOneWidget,
    );
    expect($('Guest Willow'), findsOneWidget);
  });

  patrolWidgetTest('Scenario: Cancel removes the RSVP', ($) async {
    final slots = _emptySheet();
    _addSignup(
      slots,
      'lakeside-saturday',
      'lakeside-sat-easy',
      'run-test',
      'Guest Willow',
    );
    final api = scriptedApi(
      slotsFor: slots,
      onCancel: (club, slotId, current) {
        current[club] = [
          for (final slot in current[club]!)
            if (slot['id'] == slotId)
              {...slot, 'count': 0, 'signups': <Object?>[]}
            else
              slot,
        ];
      },
    );
    await pumpSchedule($, api);

    expect($('Going'), findsOneWidget);
    await $(find.byKey(const ValueKey('rsvp-lakeside-sat-easy'))).tap();
    expect($('Going'), findsNothing);
    expect($('Guest Willow'), findsNothing);
    expect($("I'm in"), findsWidgets);
  });

  patrolWidgetTest(
    'Scenario: A full pace group still lists only the first three names',
    ($) async {
      final slots = _emptySheet();
      final fast = slots['lakeside-saturday']!.firstWhere(
        (slot) => slot['id'] == 'lakeside-sat-fast',
      );
      fast['count'] = 4;
      fast['signups'] = [
        for (var i = 1; i <= 4; i++)
          {
            'clientId': 'fast-$i',
            'displayName': 'Guest $i',
            'createdAt': '2026-11-28T14:00:00.000Z',
          },
      ];
      final api = scriptedApi(slotsFor: slots);
      await pumpSchedule($, api);

      expect($('4 going'), findsOneWidget);
      expect($('Guest 1, Guest 2, Guest 3 +1'), findsOneWidget);
      expect(find.textContaining('Guest 4'), findsNothing);
    },
  );

  patrolWidgetTest('Scenario: A missed server shows no made-up counts', (
    $,
  ) async {
    final api = ClubApiClient(
      baseUrl: 'https://demo.refugesite.com',
      httpClient: MockClient((request) async {
        throw Exception('offline');
      }),
    );
    await pumpSchedule($, api);

    expect($("Can't reach the server."), findsOneWidget);
    expect(find.textContaining('going'), findsNothing);
    expect($('Live'), findsNothing);
    expect($('Easy · 11:00+ /mi'), findsNothing);
  });
}

Future<void> pumpSchedule(PatrolTester $, ClubApiClient api) {
  $.tester.view.physicalSize = const Size(1200, 2400);
  $.tester.view.devicePixelRatio = 1;
  addTearDown($.tester.view.resetPhysicalSize);
  addTearDown($.tester.view.resetDevicePixelRatio);
  return $.pumpWidgetAndSettle(
    RunClubApp(
      api: api,
      guest: MemoryGuestStore()
        ..write(runClubClientIdKey, 'run-test')
        ..write(runClubDisplayNameKey, 'Guest Willow'),
      pollInterval: null,
    ),
  );
}

Map<String, List<Map<String, Object?>>> _emptySheet() {
  return {
    'lakeside-tuesday': [
      _slot(
        'lakeside-tue-easy',
        'lakeside-tuesday',
        'Easy · 11:00+ /mi',
        '2026-11-24T12:00:00.000Z',
      ),
      _slot(
        'lakeside-tue-steady',
        'lakeside-tuesday',
        'Steady · 9:30 /mi',
        '2026-11-24T12:01:00.000Z',
      ),
      _slot(
        'lakeside-tue-fast',
        'lakeside-tuesday',
        'Fast · 8:00 /mi',
        '2026-11-24T12:02:00.000Z',
      ),
    ],
    'lakeside-thursday': [
      _slot(
        'lakeside-thu-walk',
        'lakeside-thursday',
        'Walk/Run · 13:00+ /mi',
        '2026-11-27T00:00:00.000Z',
      ),
      _slot(
        'lakeside-thu-easy',
        'lakeside-thursday',
        'Easy · 11:00 /mi',
        '2026-11-27T00:01:00.000Z',
      ),
      _slot(
        'lakeside-thu-steady',
        'lakeside-thursday',
        'Steady · 9:30 /mi',
        '2026-11-27T00:02:00.000Z',
      ),
    ],
    'lakeside-saturday': [
      _slot(
        'lakeside-sat-easy',
        'lakeside-saturday',
        'Easy · 11:00+ /mi',
        '2026-11-28T13:00:00.000Z',
      ),
      _slot(
        'lakeside-sat-steady',
        'lakeside-saturday',
        'Steady · 9:30 /mi',
        '2026-11-28T13:01:00.000Z',
      ),
      _slot(
        'lakeside-sat-fast',
        'lakeside-saturday',
        'Fast · 8:00 /mi',
        '2026-11-28T13:02:00.000Z',
      ),
    ],
  };
}

Map<String, Object?> _slot(
  String id,
  String club,
  String label,
  String startsAt,
) {
  return {
    'id': id,
    'club': club,
    'label': label,
    'startsAt': startsAt,
    'capacity': null,
    'count': 0,
    'signups': <Object?>[],
  };
}

void _addSignup(
  Map<String, List<Map<String, Object?>>> slots,
  String club,
  String slotId,
  String clientId,
  String displayName,
) {
  final slot = slots[club]!.firstWhere((item) => item['id'] == slotId);
  final signups = (slot['signups'] as List).cast<Object?>();
  signups.add({
    'clientId': clientId,
    'displayName': displayName,
    'createdAt': '2026-11-28T14:00:00.000Z',
  });
  slot['count'] = signups.length;
}

void _moveSignup(
  Map<String, List<Map<String, Object?>>> slots,
  String club,
  String slotId,
  String clientId,
  String displayName,
) {
  for (final slot in slots[club]!) {
    final signups = <Object?>[
      for (final signup in slot['signups']! as List)
        if ((signup as Map)['clientId'] != clientId) signup,
    ];
    slot['signups'] = signups;
    slot['count'] = signups.length;
  }
  _addSignup(slots, club, slotId, clientId, displayName);
}

ClubApiClient scriptedApi({
  required Map<String, List<Map<String, Object?>>> slotsFor,
  int? Function(
    String club,
    String slotId,
    Map<String, List<Map<String, Object?>>> slots,
  )?
  onSignUp,
  void Function(
    String club,
    String slotId,
    Map<String, List<Map<String, Object?>>> slots,
  )?
  onCancel,
}) {
  return ClubApiClient(
    baseUrl: 'https://demo.refugesite.com',
    httpClient: MockClient((request) async {
      final parts = request.url.pathSegments;
      final clubIndex = parts.indexOf('clubs') + 1;
      final resolvedClub = parts[clubIndex];
      if (request.method == 'GET') {
        return http.Response(
          jsonEncode({
            'club': resolvedClub,
            'slots': slotsFor[resolvedClub] ?? const <Map<String, Object?>>[],
          }),
          200,
        );
      }
      final slotId = parts[clubIndex + 2];
      if (request.method == 'POST') {
        final status = onSignUp?.call(resolvedClub, slotId, slotsFor);
        if (status == 409) {
          return http.Response(jsonEncode({'error': 'full'}), 409);
        }
        return http.Response(jsonEncode({'ok': true}), 200);
      }
      onCancel?.call(resolvedClub, slotId, slotsFor);
      return http.Response(jsonEncode({'ok': true}), 200);
    }),
  );
}
