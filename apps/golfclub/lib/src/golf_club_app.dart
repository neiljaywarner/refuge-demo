import 'dart:async';
import 'dart:math';

// Match the workspace Flutter SDK import on older Flutter releases.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:refuge_core/refuge_core.dart';
import 'package:refuge_ui/refuge_ui.dart';

import 'golf_keys.dart';
import 'guest_storage_stub.dart' if (dart.library.js_interop) 'guest_storage_web.dart';

/// Default hosted Refuge demo API origin.
const String defaultClubApiBaseUrl = 'https://demo.refugesite.com';

/// Clock callback used to evaluate [ClubConnectionStatus] deterministically in tests.
typedef ClockNow = DateTime Function();

/// Ephemeral guest identity persisted in browser `localStorage` for club demos.
class ClubGuest {
  /// Creates a [ClubGuest].
  const ClubGuest({required this.clientId, required this.displayName});

  /// Stable browser-scoped client token sent in `x-club-guest` and mutations.
  final String clientId;

  /// Friendly made-up guest display name shown on the shared sheet.
  final String displayName;

  static const _clientIdKey = 'refuge.golf.clientId';
  static const _displayNameKey = 'refuge.golf.displayName';
  static const _sampleNames = [
    'Alex M.',
    'Sam R.',
    'Jordan P.',
    'Taylor K.',
    'Morgan W.',
    'Casey D.',
  ];

  /// Loads an existing guest identity or creates and persists a new one.
  static ClubGuest loadOrCreate({Random? random}) {
    final storedId = readStorageValue(_clientIdKey)?.trim() ?? '';
    final storedName = readStorageValue(_displayNameKey)?.trim() ?? '';
    if (storedId.isNotEmpty && storedName.isNotEmpty) {
      return ClubGuest(clientId: storedId, displayName: storedName);
    }
    final rng = random ?? Random();
    final suffix = List.generate(8, (_) => rng.nextInt(36).toRadixString(36)).join();
    final created = ClubGuest(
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

/// Live Cedar Hollow Golf Club demo web app backed by [ClubApiClient].
class GolfClubApp extends StatelessWidget {
  /// Creates a [GolfClubApp].
  const GolfClubApp({
    super.key,
    this.client,
    this.baseUrl = defaultClubApiBaseUrl,
    this.guest,
    this.pollInterval = const Duration(seconds: 5),
    this.clock,
  });

  /// Optional injected [ClubApiClient] for deterministic tests.
  final ClubApiClient? client;

  /// Target demo server base URL when [client] is omitted.
  final String baseUrl;

  /// Optional fixed guest identity for tests; loads from storage when omitted.
  final ClubGuest? guest;

  /// Interval between background refreshes. Zero/negative disables timer polling.
  final Duration pollInterval;

  /// Clock provider forwarded to [ClubConnectionStatus].
  final ClockNow? clock;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Cedar Hollow Golf Club (demo)',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorSchemeSeed: const Color(0xFF2E7D32), useMaterial3: true),
    home: TeeSheetPage(
      client: client,
      baseUrl: baseUrl,
      guest: guest,
      pollInterval: pollInterval,
      clock: clock,
    ),
  );
}

/// Interactive Cedar Hollow Saturday tee sheet synchronized across browsers.
class TeeSheetPage extends StatefulWidget {
  /// Creates a [TeeSheetPage].
  const TeeSheetPage({
    super.key,
    this.client,
    this.baseUrl = defaultClubApiBaseUrl,
    this.guest,
    this.pollInterval = const Duration(seconds: 5),
    this.clock,
  });

  /// Optional injected [ClubApiClient] for widget tests.
  final ClubApiClient? client;

  /// Target demo server base URL when [client] is omitted.
  final String baseUrl;

  /// Optional fixed guest identity for widget tests.
  final ClubGuest? guest;

  /// Polling cadence (`5s` default per `#82`).
  final Duration pollInterval;

  /// Clock callback used for freshness checks.
  final ClockNow? clock;

  @override
  State<TeeSheetPage> createState() => _TeeSheetPageState();
}

class _TeeSheetPageState extends State<TeeSheetPage> {
  static const _clubSlug = 'cedar-hollow';

  http.Client? _ownedHttpClient;
  late final ClubApiClient _client;
  late final ClubGuest _guest;
  Timer? _pollTimer;

  ClubConnectionStatus _status = const ClubConnectionStatus();
  List<ClubSlot> _slots = const [];
  bool _initialLoad = true;
  bool _loading = false;
  bool _refreshQueued = false;
  String? _busySlotId;
  String? _fullNotice;

  DateTime _now() => (widget.clock ?? DateTime.now).call().toUtc();

  @override
  void initState() {
    super.initState();
    _guest = widget.guest ?? ClubGuest.loadOrCreate();
    if (widget.client != null) {
      _client = widget.client!;
    } else {
      final httpClient = http.Client();
      _ownedHttpClient = httpClient;
      _client = ClubApiClient(baseUrl: widget.baseUrl, httpClient: httpClient);
    }
    unawaited(_loadSlots());
    if (widget.pollInterval > Duration.zero) {
      _pollTimer = Timer.periodic(widget.pollInterval, (_) => unawaited(_loadSlots()));
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _ownedHttpClient?.close();
    super.dispose();
  }

  Future<void> _loadSlots() async {
    if (_loading) {
      _refreshQueued = true;
      return;
    }
    _loading = true;
    try {
      do {
        _refreshQueued = false;
        try {
          final fetched = await _client.fetchSlots(_clubSlug, guestId: _guest.clientId);
          if (!mounted) return;
          setState(() {
            _slots = fetched;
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

  Future<void> _toggleSlot(ClubSlot slot) async {
    if (_busySlotId != null) return;
    setState(() {
      _busySlotId = slot.id;
      _fullNotice = null;
    });
    final ClubWriteResult result;
    try {
      result = slot.isSignedUp
          ? await _client.cancel(club: _clubSlug, slotId: slot.id, clientId: _guest.clientId)
          : await _client.signUp(
              club: _clubSlug,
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
        await _loadSlots();
      case .full:
        const message = 'That tee time just filled up.';
        setState(() => _fullNotice = message);
        _showSnackBar(message);
        await _loadSlots();
      case .networkError:
        setState(() => _status = _status.recordFailure());
        _showSnackBar("Couldn't save, check your connection");
      case .invalidName || .invalidClient || .missingSlot:
        _showSnackBar(result.message ?? 'Unable to update tee time.');
        await _loadSlots();
    }
  }

  void _showSnackBar(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  String _leagueHeading() {
    if (_slots.isEmpty) return 'Saturday league tee sheet';
    final d = _slots.first.startsAt.toUtc();
    const weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${weekdays[d.weekday - 1]} league tee sheet, ${months[d.month - 1]} ${d.day}';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final now = _now();
    final health = _status.healthAt(now);
    final lastLoaded = _status.lastLoadedTimeLabel();
    final isStaleWithData = _slots.isNotEmpty && health == .retrying;

    return Scaffold(
      appBar: AppBar(
        title: Semantics(
          identifier: GolfKeys.title,
          header: true,
          child: const Text('Cedar Hollow Golf Club'),
        ),
        backgroundColor: cs.primaryContainer,
        actions: [
          Semantics(
            identifier: GolfKeys.refresh,
            button: true,
            label: 'Refresh tee sheet',
            child: IconButton(
              tooltip: 'Refresh tee sheet',
              onPressed: () => unawaited(_loadSlots()),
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
              _DemoBanner(guestName: _guest.displayName),
              const SizedBox(height: 10),
              Align(
                alignment: .centerLeft,
                child: Semantics(
                  identifier: GolfKeys.liveChip,
                  liveRegion: true,
                  child: LiveConnectionChip(
                    isLive: health == .live,
                    isRetrying: health == .retrying,
                    label: _status.labelAt(now),
                    detail: health == .retrying && lastLoaded != null
                        ? 'Last loaded $lastLoaded'
                        : null,
                    onRetry: health == .retrying ? () => unawaited(_loadSlots()) : null,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(_leagueHeading(), style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 4),
              const Text(
                'Up to four players per tee time. Tap "Sign up" to grab a spot; tap again to give it back.',
              ),
              if (_fullNotice != null) ...[
                const SizedBox(height: 12),
                _ConflictNoticeBanner(
                  message: _fullNotice!,
                  onDismiss: () => setState(() => _fullNotice = null),
                ),
              ],
              const SizedBox(height: 12),
              if (_initialLoad && _slots.isEmpty)
                const Padding(
                  padding: .symmetric(vertical: 32),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_slots.isEmpty)
                Semantics(
                  identifier: GolfKeys.offlineCard,
                  child: EmptyStateCard(
                    icon: Icons.cloud_off_outlined,
                    title: "Can't reach the tee sheet",
                    message:
                        'Shared tee-sheet data is unavailable right now. Check your connection and try again.',
                    actionLabel: 'Retry',
                    onAction: () => unawaited(_loadSlots()),
                  ),
                )
              else
                Opacity(
                  opacity: isStaleWithData ? 0.55 : 1,
                  child: Column(
                    children: [
                      for (final slot in _slots)
                        _SlotCard(
                          slot: slot,
                          busy: _busySlotId == slot.id,
                          onToggle: () => unawaited(_toggleSlot(slot)),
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

class _DemoBanner extends StatelessWidget {
  const _DemoBanner({required this.guestName});

  final String guestName;

  @override
  Widget build(BuildContext context) => Container(
    padding: const .all(12),
    decoration: BoxDecoration(color: const Color(0xFFFFF3C4), borderRadius: .circular(8)),
    child: Text(
      'Live shared demo as "$guestName". Cedar Hollow Golf Club uses made-up guest names on shared Postgres data; sign-ups reset nightly or on demand.',
      style: const TextStyle(fontWeight: .w600, color: Color(0xFF3F2E00)),
    ),
  );
}

class _ConflictNoticeBanner extends StatelessWidget {
  const _ConflictNoticeBanner({required this.message, required this.onDismiss});

  final String message;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      color: cs.errorContainer,
      child: Padding(
        padding: const .symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            Icon(Icons.info_outline, color: cs.onErrorContainer),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: TextStyle(color: cs.onErrorContainer, fontWeight: .w600),
              ),
            ),
            IconButton(
              tooltip: 'Dismiss notice',
              onPressed: onDismiss,
              icon: Icon(Icons.close, color: cs.onErrorContainer),
            ),
          ],
        ),
      ),
    );
  }
}

class _SlotCard extends StatelessWidget {
  const _SlotCard({required this.slot, required this.busy, required this.onToggle});

  final ClubSlot slot;
  final bool busy;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final capacity = slot.capacity ?? 4;
    final fullForOthers = slot.isFull && !slot.isSignedUp;
    final avatarBg = fullForOthers
        ? cs.errorContainer
        : slot.isSignedUp
        ? cs.primaryContainer
        : cs.secondaryContainer;
    final avatarFg = fullForOthers
        ? cs.onErrorContainer
        : slot.isSignedUp
        ? cs.onPrimaryContainer
        : cs.onSecondaryContainer;
    final subtitleText = slot.signups.isEmpty
        ? 'Open'
        : slot.signups
              .map((s) => s.isCurrentGuest ? '${s.displayName} (You)' : s.displayName)
              .join(', ');

    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: avatarBg,
          foregroundColor: avatarFg,
          child: Text('${slot.count}/$capacity'),
        ),
        title: Text(slot.label, style: Theme.of(context).textTheme.titleMedium),
        subtitle: Text(subtitleText),
        trailing: busy
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : slot.isSignedUp
            ? Semantics(
                identifier: GolfKeys.signup(slot.id),
                button: true,
                label: 'Signed up for ${slot.label}',
                child: FilledButton.icon(
                  onPressed: onToggle,
                  icon: const Icon(Icons.check),
                  label: const Text('Signed up'),
                ),
              )
            : slot.isFull
            ? Container(
                padding: const .symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(color: cs.errorContainer, borderRadius: .circular(8)),
                child: Text(
                  'Full',
                  style: TextStyle(color: cs.onErrorContainer, fontWeight: .w600),
                ),
              )
            : Semantics(
                identifier: GolfKeys.signup(slot.id),
                button: true,
                label: 'Sign up for ${slot.label}',
                child: OutlinedButton(onPressed: onToggle, child: const Text('Sign up')),
              ),
      ),
    );
  }
}
