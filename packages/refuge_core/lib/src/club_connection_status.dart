/// Connectivity health state for live shared club sheets (`#87`).
enum ClubConnectionHealth {
  /// Initial fetch has not completed yet.
  connecting,

  /// Latest fetch succeeded within [ClubConnectionStatus.freshnessWindow].
  live,

  /// Latest attempt failed or [ClubConnectionStatus.freshnessWindow] elapsed.
  retrying,
}

/// Clock-injectable status model powering `LiveConnectionChip` across club demos.
class ClubConnectionStatus {
  /// Creates a [ClubConnectionStatus].
  const ClubConnectionStatus({
    this.lastSuccessAt,
    this.lastAttemptFailed = false,
    this.freshnessWindow = const Duration(seconds: 15),
  });

  /// UTC timestamp of the most recent successful fetch, or `null` if none yet.
  final DateTime? lastSuccessAt;

  /// Whether the most recent poll/action failed to reach the server.
  final bool lastAttemptFailed;

  /// Window after [lastSuccessAt] during which data is considered live (~15s).
  final Duration freshnessWindow;

  /// Resolves the current [ClubConnectionHealth] at [now].
  ClubConnectionHealth healthAt(DateTime now) {
    final succeeded = lastSuccessAt;
    if (succeeded == null) {
      return lastAttemptFailed ? .retrying : .connecting;
    }
    if (lastAttemptFailed) return .retrying;
    final age = now.toUtc().difference(succeeded.toUtc());
    return age <= freshnessWindow ? .live : .retrying;
  }

  /// Human-readable status copy required by `#87`.
  String labelAt(DateTime now) => switch (healthAt(now)) {
    .connecting => 'Connecting to shared server…',
    .live => 'Live: shared with everyone',
    .retrying => "Can't reach the server, retrying",
  };

  /// Formats [lastSuccessAt] as `HH:mm:ss` (`local` by default, or `utc`) for stale-data notices.
  String? lastLoadedTimeLabel({bool utc = false}) {
    final loaded = lastSuccessAt;
    if (loaded == null) return null;
    final display = utc ? loaded.toUtc() : loaded.toLocal();
    final hh = display.hour.toString().padLeft(2, '0');
    final mm = display.minute.toString().padLeft(2, '0');
    final ss = display.second.toString().padLeft(2, '0');
    return '$hh:$mm:$ss';
  }

  /// Returns an updated status recording a successful fetch at [at].
  ClubConnectionStatus recordSuccess(DateTime at) => ClubConnectionStatus(
    lastSuccessAt: at.toUtc(),
    lastAttemptFailed: false,
    freshnessWindow: freshnessWindow,
  );

  /// Returns an updated status recording a failed attempt while keeping [lastSuccessAt].
  ClubConnectionStatus recordFailure() => ClubConnectionStatus(
    lastSuccessAt: lastSuccessAt,
    lastAttemptFailed: true,
    freshnessWindow: freshnessWindow,
  );
}
