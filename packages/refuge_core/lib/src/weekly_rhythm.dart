/// Supported recurring weekly rhythm card presets (`#157`).
enum WeeklyRhythmKind {
  /// Weekly study, podcast episode, or reading prompt.
  studyEpisode('study_episode'),

  /// Running or cycling club pace-group schedule.
  paceSchedule('pace_schedule'),

  /// Capped tee-sheet or foursome booking window.
  teeSheet('tee_sheet'),

  /// Premiere countdown, watch party, or listening huddle.
  watchParty('watch_party');

  const WeeklyRhythmKind(this.wireValue);

  /// Wire string stored in `tenant_template.schema.json`.
  final String wireValue;

  /// Parses [raw] or throws a [FormatException] when unrecognized.
  static WeeklyRhythmKind parse(Object? raw) {
    final value = (raw ?? '').toString().trim();
    for (final kind in WeeklyRhythmKind.values) {
      if (kind.wireValue == value) return kind;
    }
    throw FormatException('Unsupported weekly_rhythm.kind "$value".');
  }
}

/// Actionable resource or reference link displayed inside a weekly rhythm card.
class RhythmLink {
  /// Creates a [RhythmLink].
  const RhythmLink({required this.label, required this.url});

  /// Parses a [RhythmLink] from a JSON map.
  factory RhythmLink.fromJson(Map<String, dynamic> json) {
    final label = (json['label'] ?? '').toString().trim();
    final url = (json['url'] ?? '').toString().trim();
    if (label.isEmpty || url.isEmpty) {
      throw const FormatException('weekly_rhythm.links entries require non-empty label and url.');
    }
    return RhythmLink(label: label, url: url);
  }

  /// Visible button or chip caption.
  final String label;

  /// Destination URL.
  final String url;

  /// Serializes this link to JSON.
  Map<String, Object?> toJson() => {'label': label, 'url': url};
}

/// Declarative weekly focus configuration for a tenant home hero card (`#157`, `#164`).
class WeeklyRhythmConfig {
  /// Creates a [WeeklyRhythmConfig].
  const WeeklyRhythmConfig({
    required this.provenanceId,
    required this.kind,
    required this.title,
    required this.summary,
    required this.weekday,
    required this.hourUtc,
    required this.minuteUtc,
    this.ctaLabel = 'RSVP Going',
    this.callRoomId,
    this.links = const [],
  });

  /// Parses and validates a [WeeklyRhythmConfig] from JSON.
  factory WeeklyRhythmConfig.fromJson(Map<String, dynamic> json) {
    final provenanceId = (json['provenanceId'] ?? json['provenance_id'] ?? '').toString().trim();
    if (!provenanceId.startsWith('system:')) {
      throw FormatException(
        'weekly_rhythm.provenanceId must start with "system:" so prompts stay distinct from '
        'member authors (got "$provenanceId").',
      );
    }
    final title = (json['title'] ?? '').toString().trim();
    final summary = (json['summary'] ?? '').toString().trim();
    if (title.isEmpty || summary.isEmpty) {
      throw const FormatException('weekly_rhythm requires non-empty title and summary.');
    }
    final weekday = _readBoundedInt(json['weekday'], 'weekly_rhythm.weekday', 1, 7);
    final hourUtc = _readBoundedInt(json['hourUtc'] ?? json['hour_utc'], 'hourUtc', 0, 23);
    final minuteUtc = _readBoundedInt(
      json['minuteUtc'] ?? json['minute_utc'] ?? 0,
      'minuteUtc',
      0,
      59,
    );
    final rawCta = (json['ctaLabel'] ?? json['cta_label'] ?? 'RSVP Going').toString().trim();
    final rawCall = (json['callRoomId'] ?? json['call_room_id'] ?? '').toString().trim();
    final rawLinks = json['links'];
    final links = <RhythmLink>[
      if (rawLinks is List<dynamic>)
        for (final item in rawLinks)
          if (item is Map) RhythmLink.fromJson(Map<String, dynamic>.from(item)),
    ];
    return WeeklyRhythmConfig(
      provenanceId: provenanceId,
      kind: WeeklyRhythmKind.parse(json['kind']),
      title: title,
      summary: summary,
      weekday: weekday,
      hourUtc: hourUtc,
      minuteUtc: minuteUtc,
      ctaLabel: rawCta.isEmpty ? 'RSVP Going' : rawCta,
      callRoomId: rawCall.isEmpty ? null : rawCall,
      links: List.unmodifiable(links),
    );
  }

  /// Distinct system provenance identifier (`system:...`) separated from member IDs.
  final String provenanceId;

  /// Preset layout kind.
  final WeeklyRhythmKind kind;

  /// Headline for this week's gathering or prompt.
  final String title;

  /// Calm 1–2 sentence context shown under [title].
  final String summary;

  /// ISO-8601 weekday (`1` = Monday through `7` = Sunday, matching [DateTime.monday]..[DateTime.sunday]).
  final int weekday;

  /// Scheduled UTC hour (`0..23`).
  final int hourUtc;

  /// Scheduled UTC minute (`0..59`).
  final int minuteUtc;

  /// Primary 1-tap RSVP or participation call-to-action label.
  final String ctaLabel;

  /// Optional realtime huddle room identifier when [TenantFeatures.calls] is enabled.
  final String? callRoomId;

  /// Optional external or in-app reference links.
  final List<RhythmLink> links;

  /// Computes the next upcoming session strictly after [now] in UTC (`#164`).
  DateTime nextSessionUtc(DateTime now) {
    final anchor = now.toUtc();
    final daysAhead = (weekday - anchor.weekday + 7) % 7;
    final candidate = DateTime.utc(
      anchor.year,
      anchor.month,
      anchor.day + daysAhead,
      hourUtc,
      minuteUtc,
    );
    return candidate.isAfter(anchor) ? candidate : candidate.add(const Duration(days: 7));
  }

  /// Serializes this weekly rhythm configuration to JSON.
  Map<String, Object?> toJson() => {
    'provenanceId': provenanceId,
    'kind': kind.wireValue,
    'title': title,
    'summary': summary,
    'weekday': weekday,
    'hourUtc': hourUtc,
    'minuteUtc': minuteUtc,
    'ctaLabel': ctaLabel,
    if (callRoomId != null) 'callRoomId': callRoomId,
    if (links.isNotEmpty) 'links': [for (final link in links) link.toJson()],
  };
}

int _readBoundedInt(Object? raw, String field, int min, int max) {
  final parsed = raw is int ? raw : int.tryParse((raw ?? '').toString());
  if (parsed == null || parsed < min || parsed > max) {
    throw FormatException('Expected $field to be an integer in $min..$max (got "$raw").');
  }
  return parsed;
}
