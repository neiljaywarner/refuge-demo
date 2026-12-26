/// Semantics ids for Lakeside Run Club (`#173`, aligned with `#149`).
abstract final class RunKeys {
  /// App bar title.
  static const title = 'run_app_title';

  /// Refresh control in the app bar.
  static const refresh = 'run_refresh_button';

  /// Live / retrying connection chip.
  static const liveChip = 'run_live_chip';

  /// Offline empty-state card.
  static const offlineCard = 'run_offline_card';

  /// RSVP or cancel control for pace-group [slotId].
  static String rsvp(String slotId) => 'run_rsvp_$slotId';
}
