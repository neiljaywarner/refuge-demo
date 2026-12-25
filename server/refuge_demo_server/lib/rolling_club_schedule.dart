/// Rolling weekly schedule definition for a demo club seed slot (`#164`).
final class ClubSeedSlot {
  /// Creates a [ClubSeedSlot].
  const ClubSeedSlot({
    required this.id,
    required this.club,
    required this.label,
    required this.startsAt,
    required this.capacity,
  });

  /// Stable slot identifier.
  final String id;

  /// Club slug.
  final String club;

  /// Visible sheet caption.
  final String label;

  /// Next upcoming start timestamp in UTC.
  final DateTime startsAt;

  /// Maximum signups, or `null` when uncapped.
  final int? capacity;
}

/// Computes the next upcoming [weekday] (`DateTime.monday`..`DateTime.sunday`)
/// at [hourUtc]:[minuteUtc] strictly after [now] in UTC (`#164`).
DateTime nextUpcomingWeekdayUtc({
  required DateTime now,
  required int weekday,
  required int hourUtc,
  int minuteUtc = 0,
}) {
  if (weekday < DateTime.monday || weekday > DateTime.sunday) {
    throw RangeError.range(weekday, DateTime.monday, DateTime.sunday, 'weekday');
  }
  final anchor = now.toUtc();
  final daysAhead = (weekday - anchor.weekday + 7) % 7;
  final candidate = DateTime.utc(
    anchor.year,
    anchor.month,
    anchor.day + daysAhead,
    hourUtc,
    minuteUtc,
  );
  return candidate.isAfter(anchor) ? candidate : candidate.add(const .new(days: 7));
}

/// Builds the recurring upcoming-week Cedar Hollow golf and Lakeside Run Club
/// seed slots relative to [now] so demo sheets never stay stuck in past dates (`#164`).
List<ClubSeedSlot> buildSeedClubSlots(DateTime now) {
  final anchor = now.toUtc();
  final nextSatGolf = nextUpcomingWeekdayUtc(
    now: anchor,
    weekday: DateTime.saturday,
    hourUtc: 13,
    minuteUtc: 30,
  );
  final nextTueRun = nextUpcomingWeekdayUtc(now: anchor, weekday: DateTime.tuesday, hourUtc: 12);
  // Thursday 6:00 PM America/Chicago (CST, UTC-6) == Friday 00:00 UTC.
  final nextThuRun = nextUpcomingWeekdayUtc(now: anchor, weekday: DateTime.friday, hourUtc: 0);
  final nextSatRun = nextUpcomingWeekdayUtc(now: anchor, weekday: DateTime.saturday, hourUtc: 13);

  return [
    // Cedar Hollow Golf (Saturday 7:30-8:20 AM CST, cap 4).
    .new(
      id: 'cedar-0730',
      club: 'cedar-hollow',
      label: '7:30 AM',
      startsAt: nextSatGolf,
      capacity: 4,
    ),
    .new(
      id: 'cedar-0740',
      club: 'cedar-hollow',
      label: '7:40 AM',
      startsAt: nextSatGolf.add(const .new(minutes: 10)),
      capacity: 4,
    ),
    .new(
      id: 'cedar-0750',
      club: 'cedar-hollow',
      label: '7:50 AM',
      startsAt: nextSatGolf.add(const .new(minutes: 20)),
      capacity: 4,
    ),
    .new(
      id: 'cedar-0800',
      club: 'cedar-hollow',
      label: '8:00 AM',
      startsAt: nextSatGolf.add(const .new(minutes: 30)),
      capacity: 4,
    ),
    .new(
      id: 'cedar-0810',
      club: 'cedar-hollow',
      label: '8:10 AM',
      startsAt: nextSatGolf.add(const .new(minutes: 40)),
      capacity: 4,
    ),
    .new(
      id: 'cedar-0820',
      club: 'cedar-hollow',
      label: '8:20 AM',
      startsAt: nextSatGolf.add(const .new(minutes: 50)),
      capacity: 4,
    ),
    // Lakeside Run Club (Tuesday, Thursday evening, Saturday; uncapped).
    .new(
      id: 'lakeside-tue-easy',
      club: 'lakeside-tuesday',
      label: 'Easy · 11:00+ /mi',
      startsAt: nextTueRun,
      capacity: null,
    ),
    .new(
      id: 'lakeside-tue-steady',
      club: 'lakeside-tuesday',
      label: 'Steady · 9:30 /mi',
      startsAt: nextTueRun.add(const .new(minutes: 1)),
      capacity: null,
    ),
    .new(
      id: 'lakeside-tue-fast',
      club: 'lakeside-tuesday',
      label: 'Fast · 8:00 /mi',
      startsAt: nextTueRun.add(const .new(minutes: 2)),
      capacity: null,
    ),
    .new(
      id: 'lakeside-thu-walk',
      club: 'lakeside-thursday',
      label: 'Walk/Run · 13:00+ /mi',
      startsAt: nextThuRun,
      capacity: null,
    ),
    .new(
      id: 'lakeside-thu-easy',
      club: 'lakeside-thursday',
      label: 'Easy · 11:00 /mi',
      startsAt: nextThuRun.add(const .new(minutes: 1)),
      capacity: null,
    ),
    .new(
      id: 'lakeside-thu-steady',
      club: 'lakeside-thursday',
      label: 'Steady · 9:30 /mi',
      startsAt: nextThuRun.add(const .new(minutes: 2)),
      capacity: null,
    ),
    .new(
      id: 'lakeside-sat-easy',
      club: 'lakeside-saturday',
      label: 'Easy · 11:00+ /mi',
      startsAt: nextSatRun,
      capacity: null,
    ),
    .new(
      id: 'lakeside-sat-steady',
      club: 'lakeside-saturday',
      label: 'Steady · 9:30 /mi',
      startsAt: nextSatRun.add(const .new(minutes: 1)),
      capacity: null,
    ),
    .new(
      id: 'lakeside-sat-fast',
      club: 'lakeside-saturday',
      label: 'Fast · 8:00 /mi',
      startsAt: nextSatRun.add(const .new(minutes: 2)),
      capacity: null,
    ),
  ];
}
