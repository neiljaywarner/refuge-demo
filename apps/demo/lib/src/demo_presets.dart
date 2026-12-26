import 'package:flutter/material.dart';
import 'package:refuge_core/refuge_core.dart';
import 'package:refuge_ui/refuge_ui.dart';

/// Metadata key storing calm GIF or animated-text previews inside [PostMetadata.extra] (`#212`).
const kCalmMediaExtraKey = 'calm_media';

/// Reads a validated [AttachMediaOption] stored under [kCalmMediaExtraKey] on [post].
AttachMediaOption? readCalmMedia(DemoPost post) {
  final raw = post.metadata?.extra[kCalmMediaExtraKey];
  if (raw is! Map) return null;
  final id = raw['id']?.toString().trim() ?? '';
  final title = raw['title']?.toString().trim() ?? '';
  final stillUrl = raw['stillUrl']?.toString().trim() ?? '';
  final animatedUrl = raw['animatedUrl']?.toString().trim() ?? '';
  if (id.isEmpty || stillUrl.isEmpty || animatedUrl.isEmpty) return null;
  return AttachMediaOption(
    id: id,
    title: title,
    stillUrl: stillUrl,
    animatedUrl: animatedUrl,
    isAnimatedText: raw['isAnimatedText'] == true,
  );
}

/// Encodes [option] for storage inside [PostMetadata.extra] (`#212`).
Map<String, Object?> encodeCalmMedia(AttachMediaOption option) => {
  'id': option.id,
  'title': option.title,
  'stillUrl': option.stillUrl,
  'animatedUrl': option.animatedUrl,
  if (option.isAnimatedText) 'isAnimatedText': true,
};

/// Calm organizer-pinned spotlight copy for a vertical preset (`#212`).
final class DemoOrganizerSpotlight {
  /// Creates a [DemoOrganizerSpotlight].
  const DemoOrganizerSpotlight({
    required this.title,
    required this.hostName,
    required this.hostNote,
    this.moods = const [],
  });

  /// Headline for the spotlight moment.
  final String title;

  /// Display name of the host pinning this note.
  final String hostName;

  /// Warm, spoiler-free welcome message from the organizer.
  final String hostNote;

  /// Optional calm reaction check-in chips.
  final List<SpotlightMoodOption> moods;
}

/// Instant white-glove vertical presets selectable via `?preset=` or the switcher (`#171`, `#160`).
enum DemoPreset {
  /// Default neutral maker collective demo (`demo.refugesite.com`).
  maker(
    slug: 'maker',
    shortLabel: 'Maker',
    communityName: 'Northstar Maker Collective',
    tagline: 'A calm place for fictional maker demos. No real members.',
    primarySpaceName: 'Show & Tell',
    seedColor: .new(0xFF0F766E),
  ),

  /// Weekly reading and discussion study group (`?preset=study-group`).
  studyGroup(
    slug: 'study-group',
    shortLabel: 'Study Group',
    communityName: 'Text & Context Study Group',
    tagline: 'Weekly study group preview with calm reading prompts. Fictional sample data.',
    primarySpaceName: 'Weekly Study',
    seedColor: .new(0xFF0F766E),
  ),

  /// Weekly pace-group running club (`?preset=run-club`).
  runClub(
    slug: 'run-club',
    shortLabel: 'Run Club',
    communityName: 'Lakeside Run Club',
    tagline: 'Weekly pace-group run preview with route notes. Fictional sample data.',
    primarySpaceName: 'Pace Groups',
    seedColor: .new(0xFF1D4ED8),
  ),

  /// Weekly tee-sheet golf league (`?preset=golf-league`).
  golfLeague(
    slug: 'golf-league',
    shortLabel: 'Golf League',
    communityName: 'Meadowbrook Golf League',
    tagline: 'Weekly tee-sheet league preview with foursome spots. Fictional sample data.',
    primarySpaceName: 'Tee Sheet',
    seedColor: .new(0xFF15803D),
  ),

  /// Zero-trademark K-pop comeback listening club (`?preset=kpop-club`).
  kpopClub(
    slug: 'kpop-club',
    shortLabel: 'K-Pop Club',
    communityName: 'Starlight Listening Club',
    tagline:
        'Weekly comeback watch-party preview with calm sensory defaults. Fictional sample data.',
    primarySpaceName: 'Listening Party',
    seedColor: .new(0xFF6D28D9),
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

  /// Shared safety defaults. Only `kpop-club` turns on preteen-safe DM opt-in.
  SafetyPolicy get safetyPolicy => this == .kpopClub ? .preteenSafe : .open;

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
    .studyGroup => const .new(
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
        .new(
          label: 'Episode Notes',
          url: 'https://demo.refugesite.com/?preset=study-group#episode-notes',
        ),
      ],
    ),
    .runClub => const .new(
      provenanceId: 'system:preset-run-club',
      kind: .paceSchedule,
      title: 'Saturday Lakefront 5K & 10K',
      summary: 'Pick your pace group and meet by the boathouse fountain 10 minutes early.',
      weekday: DateTime.saturday,
      hourUtc: 13,
      minuteUtc: 0,
      ctaLabel: 'RSVP Going',
    ),
    .golfLeague => const .new(
      provenanceId: 'system:preset-golf-league',
      kind: .teeSheet,
      title: 'Sunday Morning 9-Hole League',
      summary: 'Claim a spot in a Sunday foursome before Friday at noon.',
      weekday: DateTime.sunday,
      hourUtc: 13,
      minuteUtc: 30,
      ctaLabel: 'Claim Spot',
    ),
    .kpopClub => const .new(
      provenanceId: 'system:preset-kpop-club',
      kind: .watchParty,
      title: 'Friday Comeback Listening Party',
      summary:
          'Join the calm comeback countdown and share spoiler-free track notes with fellow fans.',
      weekday: DateTime.friday,
      hourUtc: 23,
      minuteUtc: 0,
      ctaLabel: 'RSVP Going',
      callRoomId: 'starlight-listening-friday',
      links: [
        .new(
          label: 'Tracklist Notes',
          url: 'https://demo.refugesite.com/?preset=kpop-club#tracklist-notes',
        ),
      ],
    ),
  };

  /// Optional selectable pace-group, tee-time, or watch-party slots for [RhythmHeroCard].
  List<RhythmSlotOption> get slotOptions => switch (this) {
    .maker || .studyGroup => const [],
    .runClub => const [
      .new(id: 'pace-830', label: '8:30 min/mi', spotsRemaining: 4),
      .new(id: 'pace-930', label: '9:30 min/mi', spotsRemaining: 6),
      .new(id: 'pace-walk', label: 'Walk / Jog', spotsRemaining: 8),
    ],
    .golfLeague => const [
      .new(id: 'tee-0800', label: '08:00', spotsRemaining: 2),
      .new(id: 'tee-0810', label: '08:10', spotsRemaining: 1),
      .new(id: 'tee-0820', label: '08:20', spotsRemaining: 0),
    ],
    .kpopClub => const [
      .new(id: 'wave-preshow', label: 'Pre-Show Chat', spotsRemaining: 6),
      .new(id: 'wave-countdown', label: 'Live Countdown', spotsRemaining: 4),
      .new(id: 'wave-recap', label: 'Spoiler-Free Recap', spotsRemaining: 8),
    ],
  };

  /// Deterministic zero-trademark sample GIFs for [AttachMediaSheet] (`#212`).
  List<AttachMediaOption> get calmGifOptions => switch (this) {
    .kpopClub => const [
      .new(
        id: 'kpop-lightstick-wave',
        title: 'Calm lightstick wave',
        stillUrl: 'sample://starlight/lightstick-still',
        animatedUrl: 'sample://starlight/lightstick-animated',
      ),
      .new(
        id: 'kpop-vinyl-spin',
        title: 'Cozy vinyl spin',
        stillUrl: 'sample://starlight/vinyl-still',
        animatedUrl: 'sample://starlight/vinyl-animated',
      ),
      .new(
        id: 'kpop-stage-glow',
        title: 'Soft stage glow',
        stillUrl: 'sample://starlight/glow-still',
        animatedUrl: 'sample://starlight/glow-animated',
      ),
    ],
    _ => const [
      .new(
        id: 'calm-tea-steam',
        title: 'Warm tea steam',
        stillUrl: 'sample://calm/tea-still',
        animatedUrl: 'sample://calm/tea-animated',
      ),
      .new(
        id: 'calm-sparkle-nod',
        title: 'Quiet sparkle nod',
        stillUrl: 'sample://calm/sparkle-still',
        animatedUrl: 'sample://calm/sparkle-animated',
      ),
    ],
  };

  /// Offline-safe animated-text candidates built from [phrase] (`#212`).
  List<AttachMediaOption> calmAnimatedTextOptions(String phrase) {
    final trimmed = phrase.trim();
    final label = trimmed.isEmpty
        ? (this == .kpopClub ? 'Calm comeback!' : 'Warm welcome!')
        : trimmed;
    final slug = label.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-');
    final safeSlug = slug.isEmpty ? 'text' : slug;
    return [
      .new(
        id: 'text-soft-$safeSlug',
        title: label,
        stillUrl: 'sample://text/soft-still',
        animatedUrl: 'sample://text/soft-animated',
        isAnimatedText: true,
      ),
    ];
  }

  /// Ordered club spaces for the K-pop tenant preset. Empty for other presets.
  List<String> get clubSpaces => switch (this) {
    .kpopClub => const ['Announcements', 'Comeback Lounge', 'Listening Party', 'Fan Art'],
    _ => const [],
  };

  /// Whether this preset is a music-club vertical that can host tracklist notes.
  bool get isMusicClubVertical => this == .kpopClub;

  /// Listening Party / Comeback spotlight shown only on `?preset=kpop-club` (`#212`).
  DemoOrganizerSpotlight? get organizerSpotlight => switch (this) {
    .kpopClub => const .new(
      title: 'Listening Party / Comeback Spotlight',
      hostName: 'Minji Seo',
      hostNote:
          'Settle in with headphones at a comfortable volume. Chat stays spoiler-free until the '
          'recap wave, and cameras stay optional.',
      moods: [
        .new(id: 'cozy', label: 'Cozy', count: 6),
        .new(id: 'first-listen', label: 'First listen', count: 3),
        .new(id: 'on-repeat', label: 'On repeat', count: 4),
      ],
    ),
    _ => null,
  };

  /// Calm in-app guide bullets shown when a member taps a [RhythmLink] chip (`#203`).
  List<String> rhythmLinkNotes(RhythmLink link) => switch (this) {
    .studyGroup => const [
      'Read the 5-minute weekly passage summary at your own pace before Thursday.',
      'Bring one question or observation—there is no pressure to speak on camera.',
      'Recap notes stay pinned in Weekly Study for members who join asynchronously.',
    ],
    .kpopClub => const [
      'Pre-Show Chat (22:30 UTC): share favorite acoustic B-sides and calm predictions.',
      'Live Countdown (23:00 UTC): synchronized listening queue with zero auto-playing strobes.',
      'Spoiler-Free Recap: mark chorus or MV discussions clearly so late listeners can catch up.',
    ],
    _ => [link.url],
  };

  /// Builds the deterministic fictional sample snapshot for this preset.
  DemoSnapshot buildSnapshot() => switch (this) {
    .maker => fallbackSnapshot(.demo),
    .studyGroup => _studyGroupSnapshot(),
    .runClub => _runClubSnapshot(),
    .golfLeague => _golfLeagueSnapshot(),
    .kpopClub => _kpopClubSnapshot(),
  };
}

DemoSnapshot _studyGroupSnapshot() => .new(
  flavor: .demo,
  displayName: DemoPreset.studyGroup.communityName,
  isOfflineFallback: true,
  personas: const [
    .new(
      id: 'sg-p1',
      handle: '@hannah_notes',
      displayName: 'Hannah Brooks',
      roleLabel: 'Facilitator',
      avatarHex: '#0F766E',
      bio: 'Hosts the Thursday reading guide and keeps discussions unhurried.',
    ),
    .new(
      id: 'sg-p2',
      handle: '@devon_reads',
      displayName: 'Devon Park',
      roleLabel: 'Member',
      avatarHex: '#0369A1',
      bio: 'Shares weekly historical context notes and study questions.',
    ),
    .new(
      id: 'sg-p3',
      handle: '@samira_group',
      displayName: 'Samira Patel',
      roleLabel: 'Host',
      avatarHex: '#7C3AED',
      bio: 'Welcomes new readers and posts the weekly recap.',
    ),
  ],
  posts: [
    .new(
      id: 'sg-post-1',
      authorId: 'sg-p1',
      authorName: 'Hannah Brooks',
      authorHandle: '@hannah_notes',
      spaceName: 'Weekly Study',
      title: 'Session 4 reflection prompt: one question that stood out',
      body:
          'Share a single observation from this week’s audio episode. '
          'Everything here is fictional sample data saved only in this browser.',
      createdAt: .utc(2026, 12, 10, 18),
    ),
    .new(
      id: 'sg-post-2',
      authorId: 'sg-p2',
      authorName: 'Devon Park',
      authorHandle: '@devon_reads',
      spaceName: 'Takeaways',
      title: 'Calm reading pace checklist for busy weeks',
      body: 'Ten quiet minutes with one chapter note is plenty before Thursday’s conversation.',
      createdAt: .utc(2026, 12, 11, 14),
    ),
  ],
  calls: [
    .new(
      id: 'sg-call-1',
      title: 'Thursday Evening Study Huddle',
      hostName: 'Hannah Brooks',
      startsAt: .utc(2026, 12, 17, 23, 30),
      roomCode: 'study-group-thursday',
    ),
  ],
);

DemoSnapshot _runClubSnapshot() => .new(
  flavor: .demo,
  displayName: DemoPreset.runClub.communityName,
  isOfflineFallback: true,
  personas: const [
    .new(
      id: 'rc-p1',
      handle: '@jordan_paces',
      displayName: 'Jordan Ellis',
      roleLabel: 'Pacer',
      avatarHex: '#1D4ED8',
      bio: 'Leads the 9:30 min/mi conversational pace group every Saturday.',
    ),
    .new(
      id: 'rc-p2',
      handle: '@nadia_miles',
      displayName: 'Nadia Kim',
      roleLabel: 'Route Lead',
      avatarHex: '#0F766E',
      bio: 'Checks lakefront trail conditions and posts turnaround markers.',
    ),
    .new(
      id: 'rc-p3',
      handle: '@carlos_stride',
      displayName: 'Carlos Vega',
      roleLabel: 'Member',
      avatarHex: '#B45309',
      bio: 'Training for a first autumn half-marathon with the Saturday crew.',
    ),
  ],
  posts: [
    .new(
      id: 'rc-post-1',
      authorId: 'rc-p1',
      authorName: 'Jordan Ellis',
      authorHandle: '@jordan_paces',
      spaceName: 'Pace Groups',
      title: 'Saturday 5K & 10K pace roster is open',
      body:
          'Pick a pace chip above so pacers know who is rolling out from the boathouse. '
          'Fictional sample roster for previewing a running club.',
      createdAt: .utc(2026, 12, 12, 13),
    ),
    .new(
      id: 'rc-post-2',
      authorId: 'rc-p2',
      authorName: 'Nadia Kim',
      authorHandle: '@nadia_miles',
      spaceName: 'Route Notes',
      title: 'North path water stops and post-run coffee spot',
      body: 'Trail is clear and dry; optional coffee meetup two blocks west after the cool-down.',
      createdAt: .utc(2026, 12, 12, 16),
    ),
  ],
  calls: const [],
);

DemoSnapshot _golfLeagueSnapshot() => .new(
  flavor: .demo,
  displayName: DemoPreset.golfLeague.communityName,
  isOfflineFallback: true,
  personas: const [
    .new(
      id: 'gl-p1',
      handle: '@morgan_tee',
      displayName: 'Morgan Blake',
      roleLabel: 'Captain',
      avatarHex: '#15803D',
      bio: 'Posts weekly Sunday pairings and keeps 9-hole rounds relaxed.',
    ),
    .new(
      id: 'gl-p2',
      handle: '@tessa_greens',
      displayName: 'Tessa Grant',
      roleLabel: 'Member',
      avatarHex: '#0F766E',
      bio: 'Walks the front nine every Sunday morning.',
    ),
    .new(
      id: 'gl-p3',
      handle: '@owen_fairway',
      displayName: 'Owen Sato',
      roleLabel: 'Coordinator',
      avatarHex: '#4338CA',
      bio: 'Tracks friendly scramble pairings and clubhouse rain checks.',
    ),
  ],
  posts: [
    .new(
      id: 'gl-post-1',
      authorId: 'gl-p1',
      authorName: 'Morgan Blake',
      authorHandle: '@morgan_tee',
      spaceName: 'Tee Sheet',
      title: 'Sunday front-nine pairings — 08:20 foursome is full',
      body:
          'Grab one of the remaining 08:00 or 08:10 spots above. '
          'Fictional sample tee sheet saved locally in this browser.',
      createdAt: .utc(2026, 12, 11, 19),
    ),
    .new(
      id: 'gl-post-2',
      authorId: 'gl-p3',
      authorName: 'Owen Sato',
      authorHandle: '@owen_fairway',
      spaceName: 'Clubhouse Notes',
      title: 'Frost delay check-in protocol for early groups',
      body: 'We post any 15-minute frost shift here by 7:00 AM Sunday.',
      createdAt: .utc(2026, 12, 12, 12),
    ),
  ],
  calls: const [],
);

DemoSnapshot _kpopClubSnapshot() => .new(
  flavor: .demo,
  displayName: DemoPreset.kpopClub.communityName,
  isOfflineFallback: true,
  personas: const [
    .new(
      id: 'kp-p1',
      handle: '@minji_notes',
      displayName: 'Minji Seo',
      roleLabel: 'Host',
      avatarHex: '#6D28D9',
      bio: 'Coordinates Friday listening rooms and keeps spoilers clearly tagged.',
    ),
    .new(
      id: 'kp-p2',
      handle: '@hana_playlists',
      displayName: 'Hana Park',
      roleLabel: 'Curator',
      avatarHex: '#0F766E',
      bio: 'Builds acoustic and B-side listening queues for quiet evening sessions.',
    ),
    .new(
      id: 'kp-p3',
      handle: '@eli_stems',
      displayName: 'Eli Cho',
      roleLabel: 'Member',
      avatarHex: '#1D4ED8',
      bio: 'Breaks down chorus harmonies, synth layers, and live-band arrangements.',
    ),
  ],
  posts: [
    .new(
      id: 'kp-post-announce',
      authorId: 'kp-p1',
      authorName: 'Minji Seo',
      authorHandle: '@minji_notes',
      spaceName: 'Announcements',
      title: 'Friday listening room opens with cameras optional',
      body: 'Headphones at a comfortable volume. Chat stays calm until the recap wave.',
      createdAt: .utc(2026, 12, 12, 18),
    ),
    .new(
      id: 'kp-post-spoiler',
      authorId: 'kp-p3',
      authorName: 'Eli Cho',
      authorHandle: '@eli_stems',
      spaceName: 'Comeback Lounge',
      title: 'Spoiler: chorus harmony stack after the second verse',
      body: 'Tagged so late listeners can hide this until they finish the first playthrough.',
      createdAt: .utc(2026, 12, 13, 11),
      metadata: PostMetadata(extra: {'kpop_spoiler': true}),
    ),
    .new(
      id: 'kp-post-1',
      authorId: 'kp-p1',
      authorName: 'Minji Seo',
      authorHandle: '@minji_notes',
      spaceName: 'Listening Party',
      title: 'Friday comeback countdown: pick your listening wave above',
      body:
          'No auto-playing strobe clips here — calm spoiler-free track notes only. '
          'Fictional sample fan club saved locally in this browser.',
      createdAt: .utc(2026, 12, 12, 20),
      metadata: PostMetadata(
        extra: {kCalmMediaExtraKey: encodeCalmMedia(DemoPreset.kpopClub.calmGifOptions.first)},
      ),
    ),
    .new(
      id: 'kp-post-2',
      authorId: 'kp-p2',
      authorName: 'Hana Park',
      authorHandle: '@hana_playlists',
      spaceName: 'Fan Art',
      title: 'Favorite late-night acoustic bridges from this season',
      body: 'Drop one mellow B-side track you keep on repeat while studying or commuting.',
      createdAt: .utc(2026, 12, 13, 15),
    ),
  ],
  calls: [
    .new(
      id: 'kp-call-1',
      title: 'Friday Listening Room Countdown',
      hostName: 'Minji Seo',
      startsAt: .utc(2026, 12, 18, 23, 0),
      roomCode: 'starlight-listening-friday',
    ),
  ],
);
