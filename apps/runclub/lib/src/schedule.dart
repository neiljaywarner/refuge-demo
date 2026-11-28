import 'dart:async';

import 'package:flutter/material.dart';
import 'package:refuge_core/refuge_core.dart';

import 'guest.dart';

export 'guest.dart';

/// Demo server the hosted run club calls.
///
/// Override with `--dart-define=CLUB_API_BASE=...` for a local server.
const clubApiBase = String.fromEnvironment(
  'CLUB_API_BASE',
  defaultValue: 'https://demo.refugesite.com',
);

/// Banner copy for the live shared RSVP list.
const runClubDemoBanner =
    'Demo with real shared data. Guest names are made up, Lakeside Run Club is fictional, and the list resets nightly or on demand.';

/// Shown when the demo server does not answer.
const cantReachServerMessage = "Can't reach the server.";

/// Lakeside schedule. Counts and names come from the server, not this list.
class RunClubApp extends StatefulWidget {
  /// Creates the app. Tests pass [api], [guest], and a null [pollInterval].
  const RunClubApp({
    super.key,
    this.api,
    this.guest,
    this.pollInterval = const Duration(seconds: 5),
  });

  /// Club API. Null uses [clubApiBase].
  final ClubApiClient? api;

  /// Guest store. Null uses an in-memory store.
  final GuestStore? guest;

  /// How often to reload RSVPs. Null disables polling.
  final Duration? pollInterval;

  @override
  State<RunClubApp> createState() => _RunClubAppState();
}

class _GroupRun {
  const _GroupRun({
    required this.club,
    required this.day,
    required this.heading,
    required this.detail,
    required this.groups,
  });

  final String club;
  final String day;
  final String heading;
  final String detail;
  final List<_PaceGroup> groups;
}

class _PaceGroup {
  const _PaceGroup({required this.slotId, required this.shortName});

  final String slotId;
  final String shortName;
}

const _runs = <_GroupRun>[
  _GroupRun(
    club: 'lakeside-saturday',
    day: 'Saturday',
    heading: 'Saturday 7:00 AM: Long Run',
    detail: 'Trailhead parking lot · 6-12 mi',
    groups: [
      _PaceGroup(slotId: 'lakeside-sat-easy', shortName: 'Easy'),
      _PaceGroup(slotId: 'lakeside-sat-steady', shortName: 'Steady'),
      _PaceGroup(slotId: 'lakeside-sat-fast', shortName: 'Fast'),
    ],
  ),
  _GroupRun(
    club: 'lakeside-tuesday',
    day: 'Tuesday',
    heading: 'Tuesday 6:00 AM: Track Tuesday',
    detail: 'High school track · 4-5 mi',
    groups: [
      _PaceGroup(slotId: 'lakeside-tue-easy', shortName: 'Easy'),
      _PaceGroup(slotId: 'lakeside-tue-steady', shortName: 'Steady'),
      _PaceGroup(slotId: 'lakeside-tue-fast', shortName: 'Fast'),
    ],
  ),
  _GroupRun(
    club: 'lakeside-thursday',
    day: 'Thursday',
    heading: 'Thursday 6:00 PM: Social Run',
    detail: 'Lakeside Coffee · 3 mi',
    groups: [
      _PaceGroup(slotId: 'lakeside-thu-walk', shortName: 'Walk/Run'),
      _PaceGroup(slotId: 'lakeside-thu-easy', shortName: 'Easy'),
      _PaceGroup(slotId: 'lakeside-thu-steady', shortName: 'Steady'),
    ],
  ),
];

class _RunClubAppState extends State<RunClubApp> {
  ClubApiClient? _ownedApi;
  late final ClubApiClient _api;
  late final RunClubGuest _guest;
  Timer? _poll;
  Map<String, List<ClubSlot>> _byClub = const {};
  String? _loadError;
  var _loaded = false;

  @override
  void initState() {
    super.initState();
    _api = widget.api ?? (_ownedApi = ClubApiClient(baseUrl: clubApiBase));
    _guest = loadRunClubGuest(widget.guest ?? MemoryGuestStore());
    final interval = widget.pollInterval;
    if (interval != null) {
      _poll = Timer.periodic(interval, (_) => unawaited(_load(silent: true)));
    }
    unawaited(_load());
  }

  @override
  void dispose() {
    _poll?.cancel();
    _ownedApi?.dispose();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    try {
      final entries = await Future.wait([
        for (final run in _runs) _api.fetchSlots(run.club),
      ]);
      if (!mounted) return;
      setState(() {
        _byClub = {
          for (var i = 0; i < _runs.length; i++) _runs[i].club: entries[i],
        };
        _loaded = true;
        _loadError = null;
      });
    } catch (_) {
      if (!mounted || silent) return;
      setState(() {
        _loaded = true;
        _byClub = const {};
        _loadError = cantReachServerMessage;
      });
    }
  }

  Future<void> _toggle(_GroupRun run, ClubSlot slot) async {
    final mine = slot.signups.any(
      (signup) => signup.clientId == _guest.clientId,
    );
    try {
      if (mine) {
        await _api.cancel(
          club: run.club,
          slotId: slot.id,
          clientId: _guest.clientId,
        );
      } else {
        await _api.signUp(
          club: run.club,
          slotId: slot.id,
          clientId: _guest.clientId,
          displayName: _guest.displayName,
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadError = cantReachServerMessage);
    }
    await _load(silent: true);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Lakeside Run Club (demo)',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFE4572E)),
        useMaterial3: true,
      ),
      home: Builder(builder: _buildSchedule),
    );
  }

  Widget _buildSchedule(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final live = _loaded && _loadError == null;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lakeside Run Club'),
        backgroundColor: colors.primaryContainer,
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () => unawaited(_load()),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const _Banner(),
          const SizedBox(height: 12),
          if (!_loaded) const Text('Loading the schedule.'),
          if (_loadError != null) Text(_loadError!),
          if (live) const Text('Live'),
          if (live) ...[
            Text(
              "This week's group runs",
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const Text(
              'Pick a pace group. One RSVP per run. Tap I\'m in, then Going to cancel.',
            ),
            const SizedBox(height: 12),
            for (final run in _runs)
              _RunCard(
                run: run,
                slots: _byClub[run.club] ?? const [],
                guest: _guest,
                onToggle: _toggle,
              ),
          ],
        ],
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3C4),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Text(
        runClubDemoBanner,
        style: TextStyle(fontWeight: FontWeight.bold),
      ),
    );
  }
}

class _RunCard extends StatelessWidget {
  const _RunCard({
    required this.run,
    required this.slots,
    required this.guest,
    required this.onToggle,
  });

  final _GroupRun run;
  final List<ClubSlot> slots;
  final RunClubGuest guest;
  final Future<void> Function(_GroupRun run, ClubSlot slot) onToggle;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(run.heading, style: Theme.of(context).textTheme.titleLarge),
            Text(run.detail),
            const SizedBox(height: 8),
            for (final group in run.groups)
              _PaceRow(
                run: run,
                group: group,
                slot: _slotFor(group),
                guest: guest,
                onToggle: onToggle,
              ),
          ],
        ),
      ),
    );
  }

  ClubSlot? _slotFor(_PaceGroup group) {
    for (final slot in slots) {
      if (slot.id == group.slotId) return slot;
    }
    return null;
  }
}

class _PaceRow extends StatelessWidget {
  const _PaceRow({
    required this.run,
    required this.group,
    required this.slot,
    required this.guest,
    required this.onToggle,
  });

  final _GroupRun run;
  final _PaceGroup group;
  final ClubSlot? slot;
  final RunClubGuest guest;
  final Future<void> Function(_GroupRun run, ClubSlot slot) onToggle;

  @override
  Widget build(BuildContext context) {
    final current = slot;
    if (current == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text('${group.shortName} is not on the server.'),
      );
    }
    final mine = current.signups.any(
      (signup) => signup.clientId == guest.clientId,
    );
    final names = _nameLine(current);
    final countLabel =
        '${run.day} ${group.shortName} count ${current.count} going';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  current.label,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Semantics(
                  label: countLabel,
                  excludeSemantics: true,
                  child: Text('${current.count} going'),
                ),
                if (names.isNotEmpty) Text(names),
              ],
            ),
          ),
          mine
              ? Semantics(
                  identifier: 'rsvp-${current.id}',
                  button: true,
                  label: 'Going for ${run.day} ${group.shortName}',
                  child: FilledButton.icon(
                    key: ValueKey('rsvp-${current.id}'),
                    onPressed: () => unawaited(onToggle(run, current)),
                    icon: const Icon(Icons.check),
                    label: const Text('Going'),
                  ),
                )
              : Semantics(
                  identifier: 'rsvp-${current.id}',
                  button: true,
                  label: "I'm in for ${run.day} ${group.shortName}",
                  child: OutlinedButton(
                    key: ValueKey('rsvp-${current.id}'),
                    onPressed: () => unawaited(onToggle(run, current)),
                    child: const Text("I'm in"),
                  ),
                ),
        ],
      ),
    );
  }
}

String _nameLine(ClubSlot slot) {
  if (slot.signups.isEmpty) return '';
  final shown = slot.signups
      .take(3)
      .map((signup) => signup.displayName)
      .join(', ');
  final extra = slot.count - 3;
  if (extra > 0) return '$shown +$extra';
  return shown;
}
