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
///
/// Each slot computes its next occurrence independently from its own weekday,
/// hour, and minute so remaining slots in an active window stay on today's sheet.
List<ClubSeedSlot> buildSeedClubSlots(DateTime now) {
  final anchor = now.toUtc();

  ClubSeedSlot slot({
    required String id,
    required String club,
    required String label,
    required int weekday,
    required int hourUtc,
    int minuteUtc = 0,
    int? capacity,
  }) => .new(
    id: id,
    club: club,
    label: label,
    startsAt: nextUpcomingWeekdayUtc(
      now: anchor,
      weekday: weekday,
      hourUtc: hourUtc,
      minuteUtc: minuteUtc,
    ),
    capacity: capacity,
  );

  return [
    // Cedar Hollow Golf (Saturday 7:30-8:20 AM CST, cap 4).
    slot(
      id: 'cedar-0730',
      club: 'cedar-hollow',
      label: '7:30 AM',
      weekday: DateTime.saturday,
      hourUtc: 13,
      minuteUtc: 30,
      capacity: 4,
    ),
    slot(
      id: 'cedar-0740',
      club: 'cedar-hollow',
      label: '7:40 AM',
      weekday: DateTime.saturday,
      hourUtc: 13,
      minuteUtc: 40,
      capacity: 4,
    ),
    slot(
      id: 'cedar-0750',
      club: 'cedar-hollow',
      label: '7:50 AM',
      weekday: DateTime.saturday,
      hourUtc: 13,
      minuteUtc: 50,
      capacity: 4,
    ),
    slot(
      id: 'cedar-0800',
      club: 'cedar-hollow',
      label: '8:00 AM',
      weekday: DateTime.saturday,
      hourUtc: 14,
      capacity: 4,
    ),
    slot(
      id: 'cedar-0810',
      club: 'cedar-hollow',
      label: '8:10 AM',
      weekday: DateTime.saturday,
      hourUtc: 14,
      minuteUtc: 10,
      capacity: 4,
    ),
    slot(
      id: 'cedar-0820',
      club: 'cedar-hollow',
      label: '8:20 AM',
      weekday: DateTime.saturday,
      hourUtc: 14,
      minuteUtc: 20,
      capacity: 4,
    ),
    // Lakeside Run Club (Tuesday, Thursday evening == Friday 00:00 UTC, Saturday; uncapped).
    slot(
      id: 'lakeside-tue-easy',
      club: 'lakeside-tuesday',
      label: 'Easy · 11:00+ /mi',
      weekday: DateTime.tuesday,
      hourUtc: 12,
    ),
    slot(
      id: 'lakeside-tue-steady',
      club: 'lakeside-tuesday',
      label: 'Steady · 9:30 /mi',
      weekday: DateTime.tuesday,
      hourUtc: 12,
      minuteUtc: 1,
    ),
    slot(
      id: 'lakeside-tue-fast',
      club: 'lakeside-tuesday',
      label: 'Fast · 8:00 /mi',
      weekday: DateTime.tuesday,
      hourUtc: 12,
      minuteUtc: 2,
    ),
    slot(
      id: 'lakeside-thu-walk',
      club: 'lakeside-thursday',
      label: 'Walk/Run · 13:00+ /mi',
      weekday: DateTime.friday,
      hourUtc: 0,
    ),
    slot(
      id: 'lakeside-thu-easy',
      club: 'lakeside-thursday',
      label: 'Easy · 11:00 /mi',
      weekday: DateTime.friday,
      hourUtc: 0,
      minuteUtc: 1,
    ),
    slot(
      id: 'lakeside-thu-steady',
      club: 'lakeside-thursday',
      label: 'Steady · 9:30 /mi',
      weekday: DateTime.friday,
      hourUtc: 0,
      minuteUtc: 2,
    ),
    slot(
      id: 'lakeside-sat-easy',
      club: 'lakeside-saturday',
      label: 'Easy · 11:00+ /mi',
      weekday: DateTime.saturday,
      hourUtc: 13,
    ),
    slot(
      id: 'lakeside-sat-steady',
      club: 'lakeside-saturday',
      label: 'Steady · 9:30 /mi',
      weekday: DateTime.saturday,
      hourUtc: 13,
      minuteUtc: 1,
    ),
    slot(
      id: 'lakeside-sat-fast',
      club: 'lakeside-saturday',
      label: 'Fast · 8:00 /mi',
      weekday: DateTime.saturday,
      hourUtc: 13,
      minuteUtc: 2,
    ),
  ];
}
