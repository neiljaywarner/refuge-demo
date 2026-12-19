import 'dart:async';
import 'dart:math';

// Match the workspace Flutter SDK import on older Flutter releases.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:refuge_core/refuge_core.dart';
import 'package:refuge_ui/refuge_ui.dart';

import 'guest_storage_stub.dart' if (dart.library.js_interop) 'guest_storage_web.dart';
import 'run_keys.dart';

/// Default hosted Refuge demo API origin.
const String defaultRunClubApiBaseUrl = 'https://demo.refugesite.com';

/// Clock callback used to evaluate [ClubConnectionStatus] deterministically in tests.
typedef RunClockNow = DateTime Function();

/// Ephemeral guest identity persisted in browser `localStorage` for Lakeside Run Club.
class RunClubGuest {
  /// Creates a [RunClubGuest].
  const RunClubGuest({required this.clientId, required this.displayName});

  /// Stable browser-scoped client token sent in `x-club-guest` and mutations.
  final String clientId;

  /// Friendly made-up guest display name shown on pace groups.
  final String displayName;

  static const _clientIdKey = 'refuge.run.clientId';
  static const _displayNameKey = 'refuge.run.displayName';
  static const _sampleNames = [
    'Alex M.',
    'Sam R.',
    'Jordan P.',
    'Taylor K.',
    'Morgan W.',
    'Casey D.',
  ];

  /// Loads an existing guest identity or creates and persists a new one.
  static RunClubGuest loadOrCreate({Random? random}) {
    final storedId = readStorageValue(_clientIdKey)?.trim() ?? '';
    final storedName = readStorageValue(_displayNameKey)?.trim() ?? '';
    if (storedId.isNotEmpty && storedName.isNotEmpty) {
      return RunClubGuest(clientId: storedId, displayName: storedName);
    }
    final rng = random ?? Random();
    final suffix = List.generate(8, (_) => rng.nextInt(36).toRadixString(36)).join();
    final created = RunClubGuest(
      clientId: storedId.isNotEmpty ? storedId : 'guest-$suffix',
      displayName: storedName.isNotEmpty
          ? storedName
          : _sampleNames[rng.nextInt(_sampleNames.length)],
    );
    writeStorageValue(_clientIdKey, created.clientId);
    writeStorageValue(_displayNameKey, created.displayName);
    return created;
  }
}

class _RunMetadata {
  const _RunMetadata(this.slug, this.heading, this.locationAndDistance);

  final String slug;
  final String heading;
  final String locationAndDistance;
}

const _lakesideRuns = [
  _RunMetadata('lakeside-tuesday', 'Tuesday 6:00 AM: Track Tuesday', 'High school track · 4-5 mi'),
  _RunMetadata('lakeside-thursday', 'Thursday 6:00 PM: Social Run', 'Lakeside Coffee · 3 mi'),
  _RunMetadata(
    'lakeside-saturday',
    'Saturday 7:00 AM: Long Run',
    'Trailhead parking lot · 6-12 mi',
  ),
];

/// Normalizes seeded Thursday Easy pace label (`11:00 /mi` -> `11:00+ /mi`) per `#99`.
String formatPaceLabel(String rawLabel) =>
    rawLabel.replaceFirst('Easy · 11:00 /mi', 'Easy · 11:00+ /mi');

/// Live Lakeside Run Club demo web app backed by [ClubApiClient].
class RunClubApp extends StatelessWidget {
  /// Creates a [RunClubApp].
  const RunClubApp({
    super.key,
    this.client,
    this.baseUrl = defaultRunClubApiBaseUrl,
    this.guest,
    this.pollInterval = const Duration(seconds: 5),
    this.clock,
  });

  /// Optional injected [ClubApiClient] for deterministic tests.
  final ClubApiClient? client;

  /// Target demo server base URL when [client] is omitted.
  final String baseUrl;

  /// Optional fixed guest identity for tests; loads from storage when omitted.
  final RunClubGuest? guest;

  /// Polling cadence (`5s` default per `#83`). Zero/negative disables background timer.
  final Duration pollInterval;

  /// Clock provider forwarded to [ClubConnectionStatus].
  final RunClockNow? clock;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Lakeside Run Club (demo)',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorSchemeSeed: const Color(0xFFE4572E), useMaterial3: true),
    home: SchedulePage(
      client: client,
      baseUrl: baseUrl,
      guest: guest,
      pollInterval: pollInterval,
      clock: clock,
    ),
  );
}

/// Interactive Lakeside Run Club weekly schedule synchronized across browsers.
class SchedulePage extends StatefulWidget {
  /// Creates a [SchedulePage].
  const SchedulePage({
    super.key,
    this.client,
    this.baseUrl = defaultRunClubApiBaseUrl,
    this.guest,
    this.pollInterval = const Duration(seconds: 5),
    this.clock,
  });

  /// Optional injected [ClubApiClient] for widget tests.
  final ClubApiClient? client;

  /// Target demo server base URL when [client] is omitted.
  final String baseUrl;

  /// Optional fixed guest identity for widget tests.
  final RunClubGuest? guest;

  /// Background polling cadence.
  final Duration pollInterval;

  /// Clock callback used for freshness checks.
  final RunClockNow? clock;

  @override
  State<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends State<SchedulePage> {
  http.Client? _ownedHttpClient;
  late final ClubApiClient _client;
  late final RunClubGuest _guest;
  Timer? _pollTimer;

  ClubConnectionStatus _status = const ClubConnectionStatus();
  Map<String, List<ClubSlot>> _runs = const {};
  bool _initialLoad = true;
  bool _loading = false;
  bool _refreshQueued = false;
  String? _busySlotId;

  DateTime _now() => (widget.clock ?? DateTime.now).call().toUtc();

  @override
  void initState() {
    super.initState();
    _guest = widget.guest ?? RunClubGuest.loadOrCreate();
    if (widget.client != null) {
      _client = widget.client!;
    } else {
      final httpClient = http.Client();
      _ownedHttpClient = httpClient;
      _client = ClubApiClient(baseUrl: widget.baseUrl, httpClient: httpClient);
    }
    unawaited(_loadRuns());
    if (widget.pollInterval > Duration.zero) {
      _pollTimer = Timer.periodic(widget.pollInterval, (_) => unawaited(_loadRuns()));
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _ownedHttpClient?.close();
    super.dispose();
  }

  Future<void> _loadRuns() async {
    if (_loading) {
      _refreshQueued = true;
      return;
    }
    _loading = true;
    try {
      do {
        _refreshQueued = false;
        try {
          final results = await Future.wait([
            for (final run in _lakesideRuns) _client.fetchSlots(run.slug, guestId: _guest.clientId),
          ]);
          if (!mounted) return;
          setState(() {
            _runs = {
              for (var i = 0; i < _lakesideRuns.length; i += 1) _lakesideRuns[i].slug: results[i],
            };
            _status = _status.recordSuccess(_now());
            _initialLoad = false;
          });
        } on ClubApiException {
          if (!mounted) return;
          setState(() {
            _status = _status.recordFailure();
            _initialLoad = false;
          });
        }
      } while (_refreshQueued && mounted);
    } finally {
      _loading = false;
    }
  }

  Future<void> _togglePaceGroup(ClubSlot slot) async {
    if (_busySlotId != null) return;
    setState(() => _busySlotId = slot.id);
    final ClubWriteResult result;
    try {
      result = slot.isSignedUp
          ? await _client.cancel(club: slot.club, slotId: slot.id, clientId: _guest.clientId)
          : await _client.signUp(
              club: slot.club,
              slotId: slot.id,
              clientId: _guest.clientId,
              displayName: _guest.displayName,
            );
    } finally {
      if (mounted) setState(() => _busySlotId = null);
    }
    if (!mounted) return;

    switch (result.status) {
      case .ok:
        await _loadRuns();
      case .networkError:
        setState(() => _status = _status.recordFailure());
        _showSnackBar("Couldn't save, check your connection");
      case .full || .invalidName || .invalidClient || .missingSlot:
        _showSnackBar(result.message ?? 'Unable to update RSVP.');
        await _loadRuns();
    }
  }

  void _showSnackBar(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final now = _now();
    final health = _status.healthAt(now);
    final lastLoaded = _status.lastLoadedTimeLabel();
    final isStaleWithData = _runs.isNotEmpty && health == .retrying;

    return Scaffold(
      appBar: AppBar(
        title: Semantics(
          identifier: RunKeys.title,
          header: true,
          child: const Text('Lakeside Run Club'),
        ),
        backgroundColor: cs.primaryContainer,
        actions: [
          Semantics(
            identifier: RunKeys.refresh,
            button: true,
            label: 'Refresh schedule',
            child: IconButton(
              tooltip: 'Refresh schedule',
              onPressed: () => unawaited(_loadRuns()),
              icon: const Icon(Icons.refresh),
            ),
          ),
        ],
      ),
      body: Align(
        alignment: .topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ListView(
            padding: const .all(16),
            children: [
              _RunDemoBanner(guestName: _guest.displayName),
              const SizedBox(height: 10),
              Align(
                alignment: .centerLeft,
                child: Semantics(
                  identifier: RunKeys.liveChip,
                  liveRegion: true,
                  child: LiveConnectionChip(
                    isLive: health == .live,
                    isRetrying: health == .retrying,
                    label: _status.labelAt(now),
                    detail: health == .retrying && lastLoaded != null
                        ? 'Last loaded $lastLoaded'
                        : null,
                    onRetry: health == .retrying ? () => unawaited(_loadRuns()) : null,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text("This week's group runs", style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 4),
              const Text(
                'Pick your pace group and tap "I\'m in" so the leader knows who to wait for.',
              ),
              const SizedBox(height: 12),
              if (_initialLoad && _runs.isEmpty)
                const Padding(
                  padding: .symmetric(vertical: 32),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_runs.isEmpty)
                Semantics(
                  identifier: RunKeys.offlineCard,
                  child: EmptyStateCard(
                    icon: Icons.cloud_off_outlined,
                    title: "Can't reach the run schedule",
                    message:
                        'Shared pace-group data is unavailable right now. Check your connection and try again.',
                    actionLabel: 'Retry',
                    onAction: () => unawaited(_loadRuns()),
                  ),
                )
              else
                Opacity(
                  opacity: isStaleWithData ? 0.55 : 1,
                  child: Column(
                    children: [
                      for (final run in _lakesideRuns)
                        _GroupRunCard(
                          metadata: run,
                          slots: _runs[run.slug] ?? const [],
                          busySlotId: _busySlotId,
                          onToggle: (slot) => unawaited(_togglePaceGroup(slot)),
                        ),
                    ],
                  ),
                ),
              const SizedBox(height: 16),
              const Text('A live Refuge demo backed by shared Postgres.', textAlign: .center),
            ],
          ),
        ),
      ),
    );
  }
}

class _RunDemoBanner extends StatelessWidget {
  const _RunDemoBanner({required this.guestName});

  final String guestName;

  @override
  Widget build(BuildContext context) => Container(
    padding: const .all(12),
    decoration: BoxDecoration(color: const Color(0xFFFFF3C4), borderRadius: .circular(8)),
    child: Text(
      'Live shared demo as "$guestName". Lakeside Run Club uses made-up guest names on shared Postgres data; RSVPs reset nightly or on demand.',
      style: const TextStyle(fontWeight: .w600, color: Color(0xFF3F2E00)),
    ),
  );
}

class _GroupRunCard extends StatelessWidget {
  const _GroupRunCard({
    required this.metadata,
    required this.slots,
    required this.busySlotId,
    required this.onToggle,
  });

  final _RunMetadata metadata;
  final List<ClubSlot> slots;
  final String? busySlotId;
  final ValueChanged<ClubSlot> onToggle;

  String _subtitleForSlot(ClubSlot slot) {
    if (slot.count == 0) return 'Be the first';
    final names = [
      for (final s in slot.signups) s.isCurrentGuest ? '${s.displayName} (You)' : s.displayName,
    ];
    if (names.isEmpty) return '${slot.count} going';
    final preview = names.take(3).join(', ');
    final extra = names.length - 3;
    final listText = extra > 0 ? '$preview +$extra more' : preview;
    return '${slot.count} going · $listText';
  }

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const .all(16),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Text(metadata.heading, style: Theme.of(context).textTheme.titleLarge),
          Text(metadata.locationAndDistance),
          const SizedBox(height: 8),
          for (final slot in slots)
            ListTile(
              contentPadding: .zero,
              leading: const Icon(Icons.directions_run),
              title: Text(formatPaceLabel(slot.label)),
              subtitle: Text(_subtitleForSlot(slot)),
              trailing: busySlotId == slot.id
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : slot.isSignedUp
                  ? Semantics(
                      identifier: RunKeys.rsvp(slot.id),
                      button: true,
                      label: 'Going to ${formatPaceLabel(slot.label)}',
                      child: FilledButton.icon(
                        onPressed: () => onToggle(slot),
                        icon: const Icon(Icons.check),
                        label: const Text('Going'),
                      ),
                    )
                  : Semantics(
                      identifier: RunKeys.rsvp(slot.id),
                      button: true,
                      label: "I'm in for ${formatPaceLabel(slot.label)}",
                      child: OutlinedButton(
                        onPressed: () => onToggle(slot),
                        child: const Text("I'm in"),
                      ),
                    ),
            ),
        ],
      ),
    ),
  );
}
