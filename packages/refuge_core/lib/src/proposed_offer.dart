/// Canonical single-source pricing, CTA, and public roadmap copy for Refuge demos.
///
/// Consumed directly by `apps/demo` and exported to JSON via
/// `packages/refuge_core/tool/export_proposed_offer.dart` so `refuge-salesdemo` never drifts.
abstract final class ProposedOffer {
  /// Proposed monthly price in whole USD.
  static const int monthlyPriceUsd = 49;

  /// Billing period suffix displayed beside [monthlyPriceUsd].
  static const String period = 'mo';

  /// Compact price badge (`$49/mo`).
  static const String priceLabel = '\$$monthlyPriceUsd/$period';

  /// Indicates pricing is proposed and nothing is purchasable yet.
  static const bool isProposed = true;

  /// Primary pricing headline shown across `salesdemo` and `demo`.
  static const String headline = '$priceLabel (proposed) for a ministry or community.';

  /// Honest non-sale disclaimer required beside every price mention.
  static const String disclaimer = 'Nothing is for sale yet, and pricing may change.';

  /// Short status badge for unavailable contact and waitlist flows.
  static const String comingSoonLabel = 'Coming soon';

  /// Button label used on `apps/demo` pilot/waitlist trigger.
  static const String pilotCtaLabel = 'Start a pilot (Coming soon)';

  /// Exact snackbar copy shown when clicking Contact, Waitlist, or Start a pilot.
  static const String comingSoonSnackbar = 'Contact is coming soon. Thanks for your interest!';

  /// Features verified live today under the Roadmap `Now` column.
  static const List<String> roadmapNow = ['Spaces', 'Feed'];

  /// Planned follow-up features kept out of `Now` under the `Soon` column.
  static const List<String> roadmapSoon = ['Direct messages', 'Events'];

  /// Deterministic JSON payload consumed by `refuge-salesdemo/build.mjs`.
  static Map<String, Object?> toJson() => {
    'monthlyPriceUsd': monthlyPriceUsd,
    'period': period,
    'priceLabel': priceLabel,
    'isProposed': isProposed,
    'headline': headline,
    'disclaimer': disclaimer,
    'comingSoonLabel': comingSoonLabel,
    'pilotCtaLabel': pilotCtaLabel,
    'comingSoonSnackbar': comingSoonSnackbar,
    'roadmapNow': roadmapNow,
    'roadmapSoon': roadmapSoon,
  };
}
