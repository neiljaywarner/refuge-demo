// Keep the Flutter SDK import for compatibility with older Flutter releases.
// ignore: deprecated_member_use
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:refuge_core/refuge_core.dart';

/// Metadata flag for K-pop tenant spoiler-tagged sample posts (`#212`).
const kKpopSpoilerExtraKey = 'kpop_spoiler';

/// Frozen sample clock so the Comeback Countdown stays deterministic in tests.
final kKpopDemoNow = DateTime.utc(2026, 12, 24, 18, 30);

/// Sample Friday comeback instant used only by the K-pop tenant preset.
final kKpopComebackAt = DateTime.utc(2026, 12, 26, 23, 0);

/// Twilight-indigo header fill for the K-pop Starlight tenant preset.
const kKpopStarlightHeader = Color(0xFF312E81);

/// Lavender-pearl header text/pill contrast for the K-pop Starlight tenant preset.
const kKpopStarlightPearl = Color(0xFFF5F3FF);

/// Formats a calm days/hours/minutes countdown for widget tests and first paint.
String formatKpopComebackCountdown(DateTime now, DateTime comebackAt) {
  final remaining = comebackAt.difference(now);
  if (remaining <= Duration.zero) return 'Comeback live';
  return '${remaining.inDays}d ${remaining.inHours.remainder(24)}h '
      '${remaining.inMinutes.remainder(60)}m';
}

/// Whether [post] is tagged as a K-pop tenant spoiler sample.
bool isKpopSpoilerPost(DemoPost post) => post.metadata?.extra[kKpopSpoilerExtraKey] == true;

/// Distinct subtle accent for a K-pop tenant space name.
({IconData icon, Color tint}) kpopSpaceAccent(String spaceName) => switch (spaceName) {
  'Announcements' => (icon: Icons.campaign_outlined, tint: const Color(0xFF4F46E5)),
  'Comeback Lounge' => (icon: Icons.nights_stay_outlined, tint: const Color(0xFF7C3AED)),
  'Listening Party' => (icon: Icons.headphones_outlined, tint: const Color(0xFF6D28D9)),
  'Fan Art' => (icon: Icons.palette_outlined, tint: const Color(0xFFA78BFA)),
  _ => (icon: Icons.forum_outlined, tint: const Color(0xFF6D28D9)),
};

/// Keys for K-pop tenant preset extras. These are not shared Refuge platform keys.
abstract final class KpopClubPresetKeys {
  /// Starlight twilight header banner on `?preset=kpop-club`.
  static const starlightBanner = ValueKey<String>('kpop-starlight-banner');

  /// Invite-Only pill on the Starlight banner.
  static const inviteOnlyPill = ValueKey<String>('kpop-invite-only-pill');

  /// Organizer pill on the Starlight banner.
  static const organizerPill = ValueKey<String>('kpop-organizer-pill');

  /// Live Comeback Countdown chip inside the organizer spotlight.
  static const countdownChip = ValueKey<String>('kpop-comeback-countdown');

  /// One-tap Hide Spoilers toggle.
  static const hideSpoilersToggle = ValueKey<String>('kpop-hide-spoilers');

  /// Blurred spoiler body for post [id].
  static ValueKey<String> spoilerBody(String id) => .new('kpop-spoiler-body-$id');

  /// Space header accent for [spaceName].
  static ValueKey<String> spaceHeader(String spaceName) => .new('kpop-space-$spaceName');
}

/// Soft twilight-indigo / lavender-pearl header chrome for the K-pop tenant preset.
class KpopStarlightBanner extends StatelessWidget {
  /// Creates the Starlight banner around [child] header content.
  const KpopStarlightBanner({super.key, required this.child});

  /// Existing header copy, role switch, and preset chips.
  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
    key: KpopClubPresetKeys.starlightBanner,
    elevation: 1.5,
    color: kKpopStarlightHeader,
    shadowColor: kKpopStarlightHeader.withValues(alpha: 0.28),
    shape: RoundedRectangleBorder(borderRadius: .circular(16)),
    child: Padding(
      padding: const .fromLTRB(16, 14, 16, 14),
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: kKpopStarlightPearl),
        child: IconTheme.merge(
          data: const IconThemeData(color: kKpopStarlightPearl),
          child: Column(
            crossAxisAlignment: .start,
            children: [
              const Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _StarlightPill(key: KpopClubPresetKeys.inviteOnlyPill, label: 'Invite-Only'),
                  _StarlightPill(key: KpopClubPresetKeys.organizerPill, label: 'Organizer'),
                ],
              ),
              const SizedBox(height: 10),
              child,
            ],
          ),
        ),
      ),
    ),
  );
}

class _StarlightPill extends StatelessWidget {
  const _StarlightPill({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: kKpopStarlightPearl.withValues(alpha: 0.16),
      borderRadius: .circular(999),
      border: Border.all(color: kKpopStarlightPearl.withValues(alpha: 0.45)),
    ),
    child: Padding(
      padding: const .symmetric(horizontal: 10, vertical: 4),
      child: Text(
        label,
        style: Theme.of(
          context,
        ).textTheme.labelSmall?.copyWith(color: kKpopStarlightPearl, fontWeight: .w600),
      ),
    ),
  );
}

/// Live Comeback Countdown chip. K-pop tenant extra, not a shared Refuge timer.
class KpopComebackCountdownChip extends StatelessWidget {
  /// Creates a deterministic countdown chip for the sample comeback.
  const KpopComebackCountdownChip({super.key, this.now, this.comebackAt});

  /// Optional clock override. Defaults to [kKpopDemoNow] so tests stay stable.
  final DateTime? now;

  /// Optional target override. Defaults to [kKpopComebackAt].
  final DateTime? comebackAt;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final label = formatKpopComebackCountdown(now ?? kKpopDemoNow, comebackAt ?? kKpopComebackAt);
    return Chip(
      key: KpopClubPresetKeys.countdownChip,
      avatar: Icon(Icons.hourglass_bottom_outlined, size: 16, color: theme.colorScheme.primary),
      label: Text('Comeback in $label'),
      visualDensity: .compact,
      materialTapTargetSize: .shrinkWrap,
    );
  }
}

/// One-tap Hide Spoilers toggle for the K-pop tenant preset.
class KpopHideSpoilersToggle extends StatelessWidget {
  /// Creates the Hide Spoilers switch.
  const KpopHideSpoilersToggle({super.key, required this.hideSpoilers, required this.onChanged});

  /// Whether spoiler-tagged posts are currently blurred.
  final bool hideSpoilers;

  /// Called when the visitor toggles spoiler hiding.
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => FilterChip(
    key: KpopClubPresetKeys.hideSpoilersToggle,
    label: Text(hideSpoilers ? 'Hide Spoilers · On' : 'Hide Spoilers'),
    selected: hideSpoilers,
    onSelected: onChanged,
  );
}

/// Blurs a spoiler-tagged post until the visitor taps to reveal it.
class KpopSpoilerBody extends StatelessWidget {
  /// Creates a spoiler body for [postId].
  const KpopSpoilerBody({
    super.key,
    required this.postId,
    required this.hidden,
    required this.onReveal,
    required this.child,
  });

  /// Post identifier used for the reveal key.
  final String postId;

  /// Whether this spoiler is currently blurred.
  final bool hidden;

  /// Reveals this post without turning Hide Spoilers off globally.
  final VoidCallback onReveal;

  /// Original post title and body.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!hidden) return child;
    return GestureDetector(
      key: KpopClubPresetKeys.spoilerBody(postId),
      onTap: onReveal,
      child: Stack(
        alignment: .center,
        children: [
          ImageFiltered(imageFilter: ImageFilter.blur(sigmaX: 6, sigmaY: 6), child: child),
          Text('Spoiler hidden · tap to reveal', style: Theme.of(context).textTheme.labelMedium),
        ],
      ),
    );
  }
}

/// Space header row with a K-pop tenant accent tint.
class KpopSpaceHeader extends StatelessWidget {
  /// Creates a tinted space header for [spaceName].
  const KpopSpaceHeader({super.key, required this.spaceName, this.trailing});

  /// Space title.
  final String spaceName;

  /// Optional trailing badge, such as Invite-only.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final accent = kpopSpaceAccent(spaceName);
    return Row(
      key: KpopClubPresetKeys.spaceHeader(spaceName),
      children: [
        Icon(accent.icon, size: 18, color: accent.tint),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            spaceName,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(color: accent.tint),
          ),
        ),
        ?trailing,
      ],
    );
  }
}
