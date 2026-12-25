import 'package:refuge_demo_server/rolling_club_schedule.dart';
import 'package:test/test.dart';

void main() {
  test('same weekday before start time returns that day', () {
    final now = DateTime.utc(2026, 12, 26, 13); // Saturday 13:00 UTC
    final next = nextUpcomingWeekdayUtc(
      now: now,
      weekday: DateTime.saturday,
      hourUtc: 13,
      minuteUtc: 30,
    );
    expect(next, DateTime.utc(2026, 12, 26, 13, 30));
  });

  test('same weekday at or after start time rolls forward 7 days', () {
    final exact = DateTime.utc(2026, 12, 26, 13, 30);
    expect(
      nextUpcomingWeekdayUtc(now: exact, weekday: DateTime.saturday, hourUtc: 13, minuteUtc: 30),
      DateTime.utc(2027, 1, 2, 13, 30),
    );
    final after = DateTime.utc(2026, 12, 26, 14);
    expect(
      nextUpcomingWeekdayUtc(now: after, weekday: DateTime.saturday, hourUtc: 13, minuteUtc: 30),
      DateTime.utc(2027, 1, 2, 13, 30),
    );
  });

  test(
    'mid-window rollover advances past slots independently while keeping upcoming slots today',
    () {
      final midWindow = DateTime.utc(2026, 12, 26, 13, 35); // Saturday 13:35 UTC
      final slots = buildSeedClubSlots(midWindow);
      final first = slots.firstWhere((s) => s.id == 'cedar-0730');
      final second = slots.firstWhere((s) => s.id == 'cedar-0740');

      expect(first.startsAt, DateTime.utc(2027, 1, 2, 13, 30));
      expect(second.startsAt, DateTime.utc(2026, 12, 26, 13, 40));
    },
  );

  test('year boundary rollover from Dec 31 computes upcoming January sessions', () {
    final nye = DateTime.utc(2026, 12, 31, 23, 59); // Thursday
    final slots = buildSeedClubSlots(nye);
    expect(slots, hasLength(15));
    expect(slots.every((s) => s.startsAt.isAfter(nye)), isTrue);
    expect(slots.every((s) => s.startsAt.year == 2027 && s.startsAt.month == 1), isTrue);

    final cedarFirst = slots.firstWhere((s) => s.id == 'cedar-0730');
    expect(cedarFirst.startsAt, DateTime.utc(2027, 1, 2, 13, 30));
    final thuRun = slots.firstWhere((s) => s.id == 'lakeside-thu-walk');
    expect(thuRun.startsAt, DateTime.utc(2027, 1, 1));
    final tueRun = slots.firstWhere((s) => s.id == 'lakeside-tue-easy');
    expect(tueRun.startsAt, DateTime.utc(2027, 1, 5, 12));
  });

  test('throws RangeError for out-of-range weekday', () {
    expect(
      () => nextUpcomingWeekdayUtc(now: .utc(2026, 12, 24), weekday: 0, hourUtc: 12),
      throwsRangeError,
    );
  });
}
