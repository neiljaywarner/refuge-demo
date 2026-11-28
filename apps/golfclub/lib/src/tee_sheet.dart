import 'dart:async';

import 'package:flutter/material.dart';
import 'package:refuge_core/refuge_core.dart';

import 'guest.dart';

export 'guest.dart';

/// Demo server the hosted golf sheet calls.
///
/// Override with `--dart-define=CLUB_API_BASE=...` for a local server.
const clubApiBase = String.fromEnvironment(
  'CLUB_API_BASE',
  defaultValue: 'https://demo.refugesite.com',
);

/// Cedar Hollow club slug seeded by the demo server.
const cedarHollowClub = 'cedar-hollow';

/// Banner copy for the live shared tee sheet.
const golfDemoBanner =
    'Demo with real shared data. Guest names are made up, Cedar Hollow is fictional, and the tee sheet resets nightly or on demand.';

/// Shown when the server rejects a signup with 409.
const teeTimeFilledMessage = 'That tee time just filled up.';

/// Cedar Hollow tee sheet.
class GolfClubApp extends StatefulWidget {
  /// Creates the app. Tests pass [api], [guest], and a null [pollInterval].
  const GolfClubApp({
    super.key,
    this.api,
    this.guest,
    this.pollInterval = const Duration(seconds: 5),
  });

  /// Club API. Null uses [clubApiBase].
  final ClubApiClient? api;

  /// Guest store. Null uses an in-memory store.
  final GuestStore? guest;

  /// How often to reload the sheet. Null disables polling.
  final Duration? pollInterval;

  @override
  State<GolfClubApp> createState() => _GolfClubAppState();
}

class _GolfClubAppState extends State<GolfClubApp> {
  ClubApiClient? _ownedApi;
  late final ClubApiClient _api;
  late final GolfGuest _guest;
  Timer? _poll;
  List<ClubSlot> _slots = const [];
  String? _notice;
  String? _loadError;
  var _loaded = false;

  @override
  void initState() {
    super.initState();
    _api = widget.api ?? (_ownedApi = ClubApiClient(baseUrl: clubApiBase));
    _guest = loadGolfGuest(widget.guest ?? MemoryGuestStore());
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
      final slots = await _api.fetchSlots(cedarHollowClub);
      if (!mounted) return;
      setState(() {
        _slots = slots;
        _loaded = true;
        _loadError = null;
      });
    } catch (_) {
      if (!mounted || silent) return;
      setState(() {
        _loaded = true;
        _loadError = "Couldn't load the tee sheet.";
      });
    }
  }

  Future<void> _toggle(ClubSlot slot) async {
    final mine = slot.signups.any(
      (signup) => signup.clientId == _guest.clientId,
    );
    try {
      if (mine) {
        await _api.cancel(
          club: cedarHollowClub,
          slotId: slot.id,
          clientId: _guest.clientId,
        );
        if (mounted) setState(() => _notice = null);
      } else {
        final result = await _api.signUp(
          club: cedarHollowClub,
          slotId: slot.id,
          clientId: _guest.clientId,
          displayName: _guest.displayName,
        );
        if (!mounted) return;
        setState(() {
          _notice = result.isFull ? teeTimeFilledMessage : null;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadError = "Couldn't update the tee sheet.");
    }
    await _load(silent: true);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cedar Hollow Golf Club (demo)',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2E7D32)),
        useMaterial3: true,
      ),
      home: Builder(builder: _buildSheet),
    );
  }

  Widget _buildSheet(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cedar Hollow Golf Club'),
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
          Text(
            "Saturday men's and women's league tee sheet",
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const Text(
            'Up to four players per tee time. Tap Sign up to take a spot. Tap Signed up to give it back.',
          ),
          if (_notice != null) ...[
            const SizedBox(height: 12),
            Text(_notice!, style: const TextStyle(fontWeight: FontWeight.bold)),
          ],
          if (_loadError != null) ...[
            const SizedBox(height: 12),
            Text(_loadError!),
          ],
          if (!_loaded) const Text('Loading the tee sheet.'),
          const SizedBox(height: 12),
          for (final slot in _slots)
            _SlotTile(slot: slot, guest: _guest, onToggle: _toggle),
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
        golfDemoBanner,
        style: TextStyle(fontWeight: FontWeight.bold),
      ),
    );
  }
}

class _SlotTile extends StatelessWidget {
  const _SlotTile({
    required this.slot,
    required this.guest,
    required this.onToggle,
  });

  final ClubSlot slot;
  final GolfGuest guest;
  final Future<void> Function(ClubSlot slot) onToggle;

  @override
  Widget build(BuildContext context) {
    final mine = slot.signups.any(
      (signup) => signup.clientId == guest.clientId,
    );
    final names = slot.signups.map((signup) => signup.displayName).join(', ');
    final capacity = slot.capacity;
    final countLabel = capacity == null
        ? '${slot.label} count ${slot.count} of open'
        : '${slot.label} count ${slot.count} of $capacity';
    return Card(
      child: ListTile(
        leading: Semantics(
          label: countLabel,
          excludeSemantics: true,
          child: CircleAvatar(child: Text('${slot.count}/${capacity ?? '-'}')),
        ),
        title: Text(
          slot.isFull ? '${slot.label} Full' : slot.label,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        subtitle: Text(names.isEmpty ? 'Open' : names),
        trailing: mine
            ? Semantics(
                identifier: 'signup-${slot.id}',
                button: true,
                label: 'Signed up for ${slot.label}',
                child: FilledButton.icon(
                  key: ValueKey('signup-${slot.id}'),
                  onPressed: () => unawaited(onToggle(slot)),
                  icon: const Icon(Icons.check),
                  label: const Text('Signed up'),
                ),
              )
            : slot.isFull
            ? const Text('Full')
            : Semantics(
                identifier: 'signup-${slot.id}',
                button: true,
                label: 'Sign up for ${slot.label}',
                child: OutlinedButton(
                  key: ValueKey('signup-${slot.id}'),
                  onPressed: () => unawaited(onToggle(slot)),
                  child: const Text('Sign up'),
                ),
              ),
      ),
    );
  }
}
