/// Semantics ids for Cedar Hollow Golf Club (`#173`, aligned with `#149`).
abstract final class GolfKeys {
  /// App bar title.
  static const title = 'golf_app_title';

  /// Refresh control in the app bar.
  static const refresh = 'golf_refresh_button';

  /// Live / retrying connection chip.
  static const liveChip = 'golf_live_chip';

  /// Offline empty-state card.
  static const offlineCard = 'golf_offline_card';

  /// Sign-up or cancel control for tee-time [slotId].
  static String signup(String slotId) => 'golf_signup_$slotId';
}
