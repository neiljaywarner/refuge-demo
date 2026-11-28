import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:refuge_core/refuge_core.dart';
import 'package:runclub/src/schedule.dart';

/// Usage: the schedule is {'steady'}
Future<void> theScheduleIs(WidgetTester tester, String mode) async {
  tester.view.physicalSize = const Size(1200, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    RunClubApp(
      api: _apiFor(mode),
      guest: MemoryGuestStore()
        ..write(runClubClientIdKey, 'run-test')
        ..write(runClubDisplayNameKey, 'Guest Willow'),
      pollInterval: null,
    ),
  );
  await tester.pumpAndSettle();
}

ClubApiClient _apiFor(String mode) {
  final slots = _emptySheet();
  if (mode == 'easy') {
    _add(slots, 'lakeside-saturday', 'lakeside-sat-easy');
  }
  if (mode == 'steady') {
    _add(slots, 'lakeside-saturday', 'lakeside-sat-steady');
  }
  return ClubApiClient(
    baseUrl: 'https://demo.refugesite.com',
    httpClient: MockClient((request) async {
      if (mode == 'offline') {
        throw Exception('offline');
      }
      final parts = request.url.pathSegments;
      final clubIndex = parts.indexOf('clubs') + 1;
      final club = parts[clubIndex];
      if (request.method == 'GET') {
        return http.Response(
          jsonEncode({'club': club, 'slots': slots[club] ?? const []}),
          200,
        );
      }
      final slotId = parts[clubIndex + 2];
      if (request.method == 'POST') {
        _move(slots, club, slotId);
      } else {
        _clear(slots, club, slotId);
      }
      return http.Response(jsonEncode({'ok': true}), 200);
    }),
  );
}

Map<String, List<Map<String, Object?>>> _emptySheet() {
  Map<String, Object?> slot(String id, String club, String label, String at) {
    return {
      'id': id,
      'club': club,
      'label': label,
      'startsAt': at,
      'capacity': null,
      'count': 0,
      'signups': <Object?>[],
    };
  }

  return {
    'lakeside-tuesday': [
      slot(
        'lakeside-tue-easy',
        'lakeside-tuesday',
        'Easy · 11:00+ /mi',
        '2026-11-24T12:00:00.000Z',
      ),
      slot(
        'lakeside-tue-steady',
        'lakeside-tuesday',
        'Steady · 9:30 /mi',
        '2026-11-24T12:01:00.000Z',
      ),
      slot(
        'lakeside-tue-fast',
        'lakeside-tuesday',
        'Fast · 8:00 /mi',
        '2026-11-24T12:02:00.000Z',
      ),
    ],
    'lakeside-thursday': [
      slot(
        'lakeside-thu-walk',
        'lakeside-thursday',
        'Walk/Run · 13:00+ /mi',
        '2026-11-27T00:00:00.000Z',
      ),
      slot(
        'lakeside-thu-easy',
        'lakeside-thursday',
        'Easy · 11:00 /mi',
        '2026-11-27T00:01:00.000Z',
      ),
      slot(
        'lakeside-thu-steady',
        'lakeside-thursday',
        'Steady · 9:30 /mi',
        '2026-11-27T00:02:00.000Z',
      ),
    ],
    'lakeside-saturday': [
      slot(
        'lakeside-sat-easy',
        'lakeside-saturday',
        'Easy · 11:00+ /mi',
        '2026-11-28T13:00:00.000Z',
      ),
      slot(
        'lakeside-sat-steady',
        'lakeside-saturday',
        'Steady · 9:30 /mi',
        '2026-11-28T13:01:00.000Z',
      ),
      slot(
        'lakeside-sat-fast',
        'lakeside-saturday',
        'Fast · 8:00 /mi',
        '2026-11-28T13:02:00.000Z',
      ),
    ],
  };
}

void _add(
  Map<String, List<Map<String, Object?>>> slots,
  String club,
  String slotId,
) {
  final slot = slots[club]!.firstWhere((item) => item['id'] == slotId);
  final signups = (slot['signups']! as List).cast<Object?>();
  signups.add({
    'clientId': 'run-test',
    'displayName': 'Guest Willow',
    'createdAt': '2026-11-28T14:00:00.000Z',
  });
  slot['count'] = signups.length;
}

void _clear(
  Map<String, List<Map<String, Object?>>> slots,
  String club,
  String slotId,
) {
  final slot = slots[club]!.firstWhere((item) => item['id'] == slotId);
  slot['signups'] = <Object?>[];
  slot['count'] = 0;
}

void _move(
  Map<String, List<Map<String, Object?>>> slots,
  String club,
  String slotId,
) {
  for (final slot in slots[club]!) {
    final signups = <Object?>[
      for (final signup in slot['signups']! as List)
        if ((signup as Map)['clientId'] != 'run-test') signup,
    ];
    slot['signups'] = signups;
    slot['count'] = signups.length;
  }
  _add(slots, club, slotId);
}
