import 'package:flutter/material.dart';
import 'package:refuge_core/refuge_core.dart';
import 'package:refuge_ui/refuge_ui.dart';

/// Instant white-glove vertical presets selectable via `?preset=` or the switcher (`#171`, `#160`).
enum DemoPreset {
  /// Default neutral maker collective demo (`demo.refugesite.com`).
  maker(
    slug: 'maker',
    shortLabel: 'Maker',
    communityName: 'Northstar Maker Collective',
    tagline: 'A calm place for fictional maker demos. No real members.',
    primarySpaceName: 'Show & Tell',
    seedColor: Color(0xFF0F766E),
  ),

  /// Weekly reading and discussion study group (`?preset=study-group`).
  studyGroup(
    slug: 'study-group',
    shortLabel: 'Study Group',
    communityName: 'Text & Context Study Group',
    tagline: 'Weekly study group preview with calm reading prompts. Fictional sample data.',
    primarySpaceName: 'Weekly Study',
    seedColor: Color(0xFF0F766E),
  ),

  /// Weekly pace-group running club (`?preset=run-club`).
  runClub(
    slug: 'run-club',
    shortLabel: 'Run Club',
    communityName: 'Lakeside Run Club',
    tagline: 'Weekly pace-group run preview with route notes. Fictional sample data.',
    primarySpaceName: 'Pace Groups',
    seedColor: Color(0xFF1D4ED8),
  ),

  /// Weekly tee-sheet golf league (`?preset=golf-league`).
  golfLeague(
    slug: 'golf-league',
    shortLabel: 'Golf League',
    communityName: 'Meadowbrook Golf League',
    tagline: 'Weekly tee-sheet league preview with foursome spots. Fictional sample data.',
    primarySpaceName: 'Tee Sheet',
    seedColor: Color(0xFF15803D),
  );

  const DemoPreset({
    required this.slug,
    required this.shortLabel,
    required this.communityName,
    required this.tagline,
    required this.primarySpaceName,
    required this.seedColor,
  });

  /// Canonical URL query value (`?preset=<slug>`).
  final String slug;

  /// Compact switcher chip label.
  final String shortLabel;

  /// Community title shown in the app bar and header card.
  final String communityName;

  /// Calm 1-sentence sample description shown in the header card.
  final String tagline;

  /// Default space name for visitor-authored notes in this preset.
  final String primarySpaceName;

  /// Material 3 seed color for this vertical preset.
  final Color seedColor;

  /// Whether this preset runs as an isolated client-side vertical preview.
  bool get isPresetPreview => this != .maker;

  /// Resolves a [DemoPreset] from a query value, falling back to [DemoPreset.maker].
  static DemoPreset fromSlug(String? raw) {
    final normalized = raw?.trim().toLowerCase();
    for (final preset in DemoPreset.values) {
      if (preset.slug == normalized) return preset;
    }
    return .maker;
  }

  /// Resolves a [DemoPreset] from a page [uri] query parameter (`?preset=...`).
  static DemoPreset fromUri(Uri uri) => fromSlug(uri.queryParameters['preset']);

  /// Optional weekly rhythm hero configuration for vertical walkthroughs.
  WeeklyRhythmConfig? get weeklyRhythm => switch (this) {
    .maker => null,
    .studyGroup => const WeeklyRhythmConfig(
      provenanceId: 'system:preset-study-group',
      kind: .studyEpisode,
      title: 'Session 4: Listening Together',
      summary:
          'Read the short weekly passage note and share one reflection before Thursday evening.',
      weekday: DateTime.thursday,
      hourUtc: 23,
      minuteUtc: 30,
      ctaLabel: 'RSVP Going',
      callRoomId: 'study-group-thursday',
      links: [
        RhythmLink(label: 'Episode Notes', url: 'https://demo.refugesite.com/?preset=study-group'),
      ],
    ),
    .runClub => const WeeklyRhythmConfig(
      provenanceId: 'system:preset-run-club',
      kind: .paceSchedule,
      title: 'Saturday Lakefront 5K & 10K',
      summary: 'Pick your pace group and meet by the boathouse fountain 10 minutes early.',
      weekday: DateTime.saturday,
      hourUtc: 13,
      minuteUtc: 0,
      ctaLabel: 'RSVP Going',
    ),
    .golfLeague => const WeeklyRhythmConfig(
      provenanceId: 'system:preset-golf-league',
      kind: .teeSheet,
      title: 'Sunday Morning 9-Hole League',
      summary: 'Claim a spot in a Sunday foursome before Friday at noon.',
      weekday: DateTime.sunday,
      hourUtc: 13,
      minuteUtc: 30,
      ctaLabel: 'Claim Spot',
    ),
  };

  /// Optional selectable pace-group or tee-time slots for [RhythmHeroCard].
  List<RhythmSlotOption> get slotOptions => switch (this) {
    .maker || .studyGroup => const [],
    .runClub => const [
      RhythmSlotOption(id: 'pace-830', label: '8:30 min/mi', spotsRemaining: 4),
      RhythmSlotOption(id: 'pace-930', label: '9:30 min/mi', spotsRemaining: 6),
      RhythmSlotOption(id: 'pace-walk', label: 'Walk / Jog', spotsRemaining: 8),
    ],
    .golfLeague => const [
      RhythmSlotOption(id: 'tee-0800', label: '08:00', spotsRemaining: 2),
      RhythmSlotOption(id: 'tee-0810', label: '08:10', spotsRemaining: 1),
      RhythmSlotOption(id: 'tee-0820', label: '08:20', spotsRemaining: 0),
    ],
  };

  /// Builds the deterministic fictional sample snapshot for this preset.
  DemoSnapshot buildSnapshot() => switch (this) {
    .maker => fallbackSnapshot(.demo),
    .studyGroup => _studyGroupSnapshot(),
    .runClub => _runClubSnapshot(),
    .golfLeague => _golfLeagueSnapshot(),
  };
}

DemoSnapshot _studyGroupSnapshot() => DemoSnapshot(
  flavor: .demo,
  displayName: DemoPreset.studyGroup.communityName,
  isOfflineFallback: true,
  personas: const [
    DemoPersona(
      id: 'sg-p1',
      handle: '@hannah_notes',
      displayName: 'Hannah Brooks',
      roleLabel: 'Facilitator',
      avatarHex: '#0F766E',
      bio: 'Hosts the Thursday reading guide and keeps discussions unhurried.',
    ),
    DemoPersona(
      id: 'sg-p2',
      handle: '@devon_reads',
      displayName: 'Devon Park',
      roleLabel: 'Member',
      avatarHex: '#0369A1',
      bio: 'Shares weekly historical context notes and study questions.',
    ),
    DemoPersona(
      id: 'sg-p3',
      handle: '@samira_group',
      displayName: 'Samira Patel',
      roleLabel: 'Host',
      avatarHex: '#7C3AED',
      bio: 'Welcomes new readers and posts the weekly recap.',
    ),
  ],
  posts: [
    DemoPost(
      id: 'sg-post-1',
      authorId: 'sg-p1',
      authorName: 'Hannah Brooks',
      authorHandle: '@hannah_notes',
      spaceName: 'Weekly Study',
      title: 'Session 4 reflection prompt: one question that stood out',
      body:
          'Share a single observation from this week’s audio episode. '
          'Everything here is fictional sample data saved only in this browser.',
      createdAt: DateTime.utc(2026, 12, 10, 18),
    ),
    DemoPost(
      id: 'sg-post-2',
      authorId: 'sg-p2',
      authorName: 'Devon Park',
      authorHandle: '@devon_reads',
      spaceName: 'Takeaways',
      title: 'Calm reading pace checklist for busy weeks',
      body: 'Ten quiet minutes with one chapter note is plenty before Thursday’s conversation.',
      createdAt: DateTime.utc(2026, 12, 11, 14),
    ),
  ],
  calls: [
    DemoCall(
      id: 'sg-call-1',
      title: 'Thursday Evening Study Huddle',
      hostName: 'Hannah Brooks',
      startsAt: DateTime.utc(2026, 12, 17, 23, 30),
      roomCode: 'study-group-thursday',
    ),
  ],
);

DemoSnapshot _runClubSnapshot() => DemoSnapshot(
  flavor: .demo,
  displayName: DemoPreset.runClub.communityName,
  isOfflineFallback: true,
  personas: const [
    DemoPersona(
      id: 'rc-p1',
      handle: '@jordan_paces',
      displayName: 'Jordan Ellis',
      roleLabel: 'Pacer',
      avatarHex: '#1D4ED8',
      bio: 'Leads the 9:30 min/mi conversational pace group every Saturday.',
    ),
    DemoPersona(
      id: 'rc-p2',
      handle: '@nadia_miles',
      displayName: 'Nadia Kim',
      roleLabel: 'Route Lead',
      avatarHex: '#0F766E',
      bio: 'Checks lakefront trail conditions and posts turnaround markers.',
    ),
    DemoPersona(
      id: 'rc-p3',
      handle: '@carlos_stride',
      displayName: 'Carlos Vega',
      roleLabel: 'Member',
      avatarHex: '#B45309',
      bio: 'Training for a first autumn half-marathon with the Saturday crew.',
    ),
  ],
  posts: [
    DemoPost(
      id: 'rc-post-1',
      authorId: 'rc-p1',
      authorName: 'Jordan Ellis',
      authorHandle: '@jordan_paces',
      spaceName: 'Pace Groups',
      title: 'Saturday 5K & 10K pace roster is open',
      body:
          'Pick a pace chip above so pacers know who is rolling out from the boathouse. '
          'Fictional sample roster for previewing a running club.',
      createdAt: DateTime.utc(2026, 12, 12, 13),
    ),
    DemoPost(
      id: 'rc-post-2',
      authorId: 'rc-p2',
      authorName: 'Nadia Kim',
      authorHandle: '@nadia_miles',
      spaceName: 'Route Notes',
      title: 'North path water stops and post-run coffee spot',
      body: 'Trail is clear and dry; optional coffee meetup two blocks west after the cool-down.',
      createdAt: DateTime.utc(2026, 12, 12, 16),
    ),
  ],
  calls: const [],
);

DemoSnapshot _golfLeagueSnapshot() => DemoSnapshot(
  flavor: .demo,
  displayName: DemoPreset.golfLeague.communityName,
  isOfflineFallback: true,
  personas: const [
    DemoPersona(
      id: 'gl-p1',
      handle: '@morgan_tee',
      displayName: 'Morgan Blake',
      roleLabel: 'Captain',
      avatarHex: '#15803D',
      bio: 'Posts weekly Sunday pairings and keeps 9-hole rounds relaxed.',
    ),
    DemoPersona(
      id: 'gl-p2',
      handle: '@tessa_greens',
      displayName: 'Tessa Grant',
      roleLabel: 'Member',
      avatarHex: '#0F766E',
      bio: 'Walks the front nine every Sunday morning.',
    ),
    DemoPersona(
      id: 'gl-p3',
      handle: '@owen_fairway',
      displayName: 'Owen Sato',
      roleLabel: 'Coordinator',
      avatarHex: '#4338CA',
      bio: 'Tracks friendly scramble pairings and clubhouse rain checks.',
    ),
  ],
  posts: [
    DemoPost(
      id: 'gl-post-1',
      authorId: 'gl-p1',
      authorName: 'Morgan Blake',
      authorHandle: '@morgan_tee',
      spaceName: 'Tee Sheet',
      title: 'Sunday front-nine pairings — 08:20 foursome is full',
      body:
          'Grab one of the remaining 08:00 or 08:10 spots above. '
          'Fictional sample tee sheet saved locally in this browser.',
      createdAt: DateTime.utc(2026, 12, 11, 19),
    ),
    DemoPost(
      id: 'gl-post-2',
      authorId: 'gl-p3',
      authorName: 'Owen Sato',
      authorHandle: '@owen_fairway',
      spaceName: 'Clubhouse Notes',
      title: 'Frost delay check-in protocol for early groups',
      body: 'We post any 15-minute frost shift here by 7:00 AM Sunday.',
      createdAt: DateTime.utc(2026, 12, 12, 12),
    ),
  ],
  calls: const [],
);
