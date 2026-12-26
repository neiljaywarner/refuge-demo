// Keep the Flutter SDK import for compatibility with older Flutter releases.
// ignore: deprecated_member_use
import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:refuge_core/refuge_core.dart';

import 'demo_entry_widgets.dart';
import 'demo_event_copy.dart';
import 'demo_keys.dart';
import 'refuge_preteen_safety_preview.dart';

/// Metadata flag for K-pop tenant spoiler-tagged sample posts (`#212`).
const kKpopSpoilerExtraKey = 'kpop_spoiler';

/// Frozen sample clock so the Comeback Countdown stays deterministic in tests.
final kKpopDemoNow = DateTime.utc(2026, 12, 24, 18, 30);

/// Next Friday 23:00 UTC listening-party instant shared by countdown and gathering.
DateTime kpopListeningPartyAt([DateTime? now]) {
  final anchor = (now ?? .now()).toUtc();
  final daysAhead = (DateTime.friday - anchor.weekday + 7) % 7;
  final candidate = DateTime.utc(anchor.year, anchor.month, anchor.day + daysAhead, 23);
  return candidate.isAfter(anchor) ? candidate : candidate.add(const Duration(days: 7));
}

/// Sample Friday comeback instant used only by the K-pop tenant preset.
DateTime get kKpopComebackAt => kpopListeningPartyAt();

/// Twilight-indigo header fill for the K-pop Starlight tenant preset.
const kKpopStarlightHeader = Color(0xFF312E81);

/// Lavender-pearl header text/pill contrast for the K-pop Starlight tenant preset.
const kKpopStarlightPearl = Color(0xFFF5F3FF);

/// Crisp pearl fill for a selected Starlight role-switch chip.
const kKpopStarlightChipSelectedFill = Color(0xFFF8F7FF);

/// Deep indigo label and checkmark on a selected Starlight role-switch chip.
const kKpopStarlightChipSelectedInk = Color(0xFF1B1464);

/// Solid indigo fill for an unselected Starlight role-switch chip.
const kKpopStarlightChipIdleFill = Color(0xFF28207A);

/// Subtle pearl outline for an unselected Starlight role-switch chip.
const kKpopStarlightChipIdleBorder = Color(0x66F8F7FF);

const _kpopWeekdays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];
const _kpopMonths = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

String _plural(int count, String singular, String plural) =>
    '$count ${count == 1 ? singular : plural}';

/// Formats a calm plain-English countdown for widget tests and first paint.
String formatKpopComebackCountdown(DateTime now, DateTime comebackAt) {
  final remaining = comebackAt.difference(now);
  if (remaining <= .zero) return 'Starting now';
  if (remaining.inHours < 1) {
    return 'Starts in ${_plural(remaining.inMinutes, 'minute', 'minutes')}';
  }
  final days = remaining.inDays;
  final hours = remaining.inHours.remainder(24);
  if (days == 0) return 'Starts in ${_plural(hours, 'hour', 'hours')}';
  if (hours == 0) return 'Starts in ${_plural(days, 'day', 'days')}';
  return 'Starts in ${_plural(days, 'day', 'days')}, ${_plural(hours, 'hour', 'hours')}';
}

/// Viewer's time zone label, such as `CST`, or `(Local)` when it has no short form.
String formatKpopLocalTimeZone(DateTime utc) => shortTimeZoneLabel(utc.toLocal().timeZoneName);

/// Viewer's local 12-hour clock, such as `5:00 PM`.
String formatKpopLocalClock(DateTime utc) {
  final local = utc.toLocal();
  final hour12 = local.hour % 12 == 0 ? 12 : local.hour % 12;
  final minute = local.minute.toString().padLeft(2, '0');
  return '$hour12:$minute ${local.hour >= 12 ? 'PM' : 'AM'}';
}

/// Listening Party schedule pill in the viewer's local time.
String formatKpopSchedulePill(DateTime sessionUtc, DateTime now) {
  final local = sessionUtc.toLocal();
  final weekday = _kpopWeekdays[local.weekday - 1];
  final clock = formatKpopLocalClock(sessionUtc);
  final zone = formatKpopLocalTimeZone(sessionUtc);
  final remaining = sessionUtc.difference(now);
  if (remaining.inDays >= 1) {
    return 'Starts in ${_plural(remaining.inDays, 'day', 'days')} · $weekday $clock $zone';
  }
  return '$weekday at $clock $zone';
}

/// Gathering detail start time, such as `Friday, December 18 at 5:00 PM`.
String formatKpopGatheringStart(DateTime utc) {
  final local = utc.toLocal();
  return '${_kpopWeekdays[local.weekday - 1]}, ${_kpopMonths[local.month - 1]} ${local.day} '
      'at ${formatKpopLocalClock(utc)} ${formatKpopLocalTimeZone(utc)}';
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

  /// Active Member / Organizer role pill on the Starlight banner.
  static const rolePill = ValueKey<String>('kpop-role-pill');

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
  const KpopStarlightBanner({super.key, required this.child, this.roleLabel = 'Member'});

  /// Existing header copy, role switch, and preset chips.
  final Widget child;

  /// Optional role kept for older call sites. The hero no longer shows it.
  final String roleLabel;

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context);
    final pearl = kKpopStarlightPearl;
    final scheme = base.colorScheme.copyWith(
      brightness: .dark,
      primary: pearl,
      onPrimary: kKpopStarlightHeader,
      onSurface: pearl,
      onSurfaceVariant: pearl.withValues(alpha: 0.88),
      surface: kKpopStarlightHeader,
      surfaceContainerHighest: pearl.withValues(alpha: 0.16),
      secondaryContainer: kKpopStarlightChipSelectedFill,
      onSecondaryContainer: kKpopStarlightChipSelectedInk,
      outline: pearl.withValues(alpha: 0.45),
      outlineVariant: pearl.withValues(alpha: 0.32),
    );
    final textTheme = base.textTheme.apply(bodyColor: pearl, displayColor: pearl);
    return Semantics(
      label: roleLabel,
      child: Card(
        key: KpopClubPresetKeys.starlightBanner,
        elevation: 1.5,
        color: kKpopStarlightHeader,
        shadowColor: kKpopStarlightHeader.withValues(alpha: 0.28),
        shape: RoundedRectangleBorder(borderRadius: .circular(16)),
        child: Theme(
          data: base.copyWith(
            colorScheme: scheme,
            textTheme: textTheme,
            iconTheme: const IconThemeData(color: kKpopStarlightPearl),
            chipTheme: base.chipTheme.copyWith(
              backgroundColor: kKpopStarlightChipIdleFill,
              selectedColor: kKpopStarlightChipSelectedFill,
              checkmarkColor: kKpopStarlightChipSelectedInk,
              labelStyle: textTheme.labelLarge?.copyWith(color: pearl),
              secondaryLabelStyle: textTheme.labelLarge?.copyWith(
                color: kKpopStarlightChipSelectedInk,
              ),
              side: const BorderSide(color: kKpopStarlightChipIdleBorder),
            ),
          ),
          child: Padding(
            padding: const .fromLTRB(16, 14, 16, 14),
            child: DefaultTextStyle.merge(
              style: const TextStyle(color: kKpopStarlightPearl),
              child: IconTheme.merge(
                data: const IconThemeData(color: kKpopStarlightPearl),
                child: Column(
                  crossAxisAlignment: .start,
                  children: [
                    if (!DemoModeScope.of(context)) ...[
                      const Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          KeyedSubtree(
                            key: DemoKeys.inviteOnlyBadge,
                            child: _StarlightPill(
                              key: KpopClubPresetKeys.inviteOnlyPill,
                              label: 'Invite-only',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                    ],
                    child,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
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
class KpopComebackCountdownChip extends StatefulWidget {
  /// Creates a countdown chip for the sample comeback.
  const KpopComebackCountdownChip({super.key, this.now, this.comebackAt});

  /// Optional clock override. When set, the chip stays frozen for tests.
  final DateTime? now;

  /// Optional target override. Defaults to [kpopListeningPartyAt].
  final DateTime? comebackAt;

  @override
  State<KpopComebackCountdownChip> createState() => _KpopComebackCountdownChipState();
}

class _KpopComebackCountdownChipState extends State<KpopComebackCountdownChip> {
  Timer? _tick;

  bool get _live => widget.now == null;

  @override
  void initState() {
    super.initState();
    _syncTicker();
  }

  @override
  void didUpdateWidget(covariant KpopComebackCountdownChip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.now != widget.now) _syncTicker();
  }

  void _syncTicker() {
    _tick?.cancel();
    _tick = null;
    if (!_live) return;
    _tick = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final clock = widget.now ?? .now();
    final target = widget.comebackAt ?? kpopListeningPartyAt(clock);
    final label = formatKpopComebackCountdown(clock, target);
    return Chip(
      key: KpopClubPresetKeys.countdownChip,
      avatar: Icon(Icons.hourglass_bottom_outlined, size: 16, color: theme.colorScheme.primary),
      label: Text(label),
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
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: .start,
      children: [
        FilterChip(
          key: KpopClubPresetKeys.hideSpoilersToggle,
          label: Text(hideSpoilers ? 'Spoilers hidden' : 'Show spoilers'),
          selected: hideSpoilers,
          onSelected: onChanged,
        ),
        const SizedBox(height: 4),
        Text(
          'Spoiler posts stay blurred until you tap them.',
          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

/// Calm Organizer-preview banner with a one-tap return to Member view.
class KpopOrganizerPreviewBanner extends StatelessWidget {
  /// Creates the Organizer preview banner.
  const KpopOrganizerPreviewBanner({super.key, required this.onBackToMember});

  /// Switches the demo preview back to Member view.
  final VoidCallback onBackToMember;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      identifier: 'kpop_organizer_preview',
      container: true,
      label: 'Organizer preview',
      child: Card(
        key: DemoKeys.organizerPreviewBanner,
        elevation: 0,
        color: theme.colorScheme.secondaryContainer,
        child: Padding(
          padding: const .fromLTRB(12, 10, 12, 8),
          child: Column(
            crossAxisAlignment: .start,
            children: [
              Text('Organizer preview', style: theme.textTheme.titleSmall),
              const SizedBox(height: 4),
              Text(
                'You are viewing organizer tools. Switch back to Member when you are done.',
                style: theme.textTheme.bodySmall,
              ),
              Align(
                alignment: .centerLeft,
                child: TextButton(
                  key: DemoKeys.organizerPreviewBackToMember,
                  onPressed: onBackToMember,
                  child: const Text('Back to Member'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Compact Member / Organizer preview kept off the Starlight hero.
class KpopDemoPreviewSwitch extends StatelessWidget {
  /// Creates the compact `Preview as` control.
  const KpopDemoPreviewSwitch({super.key, required this.isOrganizer, required this.onChanged});

  /// Whether the Organizer preview is selected.
  final bool isOrganizer;

  /// Called with `true` for Organizer and `false` for Member.
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final roleLabel = isOrganizer ? 'Organizer' : 'Member';
    return Column(
      key: DemoKeys.roleSwitch,
      crossAxisAlignment: .start,
      children: [
        Text('Demo preview', style: theme.textTheme.labelSmall),
        const SizedBox(height: 4),
        Text('Preview as: $roleLabel ▾', style: theme.textTheme.labelMedium),
        const SizedBox(height: 4),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            _previewChip(
              key: DemoKeys.roleMember,
              label: 'Member',
              selected: !isOrganizer,
              onSelected: () => onChanged(false),
            ),
            _previewChip(
              key: DemoKeys.roleOrganizer,
              label: 'Organizer',
              selected: isOrganizer,
              onSelected: () => onChanged(true),
            ),
          ],
        ),
      ],
    );
  }

  Widget _previewChip({
    required Key key,
    required String label,
    required bool selected,
    required VoidCallback onSelected,
  }) {
    final ink = selected ? kKpopStarlightChipSelectedInk : kKpopStarlightPearl;
    return ChoiceChip(
      key: key,
      visualDensity: .compact,
      materialTapTargetSize: .shrinkWrap,
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
      backgroundColor: kKpopStarlightChipIdleFill,
      selectedColor: kKpopStarlightChipSelectedFill,
      checkmarkColor: kKpopStarlightChipSelectedInk,
      labelStyle: TextStyle(color: ink),
      side: BorderSide(
        color: selected ? kKpopStarlightChipSelectedFill : kKpopStarlightChipIdleBorder,
      ),
    );
  }
}

/// K-pop DM badge with plain-English organizer approval copy.
class KpopDmApprovalBadge extends StatelessWidget {
  /// Creates the organizer-approved direct-message badge.
  const KpopDmApprovalBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      key: RefugeSafetyPreviewKeys.dmGuardrails,
      padding: const .symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: .circular(10),
      ),
      child: Text(
        'Direct messages are approved by an organizer',
        style: theme.textTheme.labelSmall,
      ),
    );
  }
}

/// Organizer-only reported posts list for the K-pop preset.
class KpopReportedPosts extends StatelessWidget {
  /// Creates the reported-posts card for [preview].
  const KpopReportedPosts({
    super.key,
    required this.preview,
    required this.onDismiss,
    required this.onHide,
  });

  /// Current demo report queue.
  final RefugePreteenSafetyPreview preview;

  /// Dismisses a reported post from the queue.
  final ValueChanged<String> onDismiss;

  /// Hides a reported post from the feed.
  final ValueChanged<String> onHide;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reports = preview.reportedPosts;
    return Card(
      key: RefugeSafetyPreviewKeys.organizerQueue,
      elevation: 0,
      child: Padding(
        padding: const .all(12),
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            Text('Reported posts', style: theme.textTheme.titleSmall),
            const SizedBox(height: 6),
            if (reports.isEmpty)
              Text('No reported posts in this demo preview.', style: theme.textTheme.bodySmall)
            else
              for (final post in reports) ...[
                Text(post.title, style: theme.textTheme.bodyMedium),
                Wrap(
                  spacing: 8,
                  children: [
                    if (preview.onBlur case final blur?)
                      TextButton(
                        key: ValueKey<String>('refuge-blur-reported-${post.id}'),
                        onPressed: () => blur(post.id),
                        child: const Text('Blur Spoiler'),
                      ),
                    TextButton(
                      key: RefugeSafetyPreviewKeys.dismissReport(post.id),
                      onPressed: () => onDismiss(post.id),
                      child: const Text('Dismiss'),
                    ),
                    TextButton(
                      key: RefugeSafetyPreviewKeys.hideReported(post.id),
                      onPressed: () => onHide(post.id),
                      child: const Text('Hide post'),
                    ),
                  ],
                ),
              ],
          ],
        ),
      ),
    );
  }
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
    final theme = Theme.of(context);
    return Semantics(
      key: KpopClubPresetKeys.spoilerBody(postId),
      container: true,
      button: true,
      label: 'Spoiler hidden, tap to reveal',
      excludeSemantics: true,
      onTap: onReveal,
      child: GestureDetector(
        onTap: onReveal,
        child: Stack(
          alignment: .center,
          children: [
            ImageFiltered(imageFilter: ImageFilter.blur(sigmaX: 6, sigmaY: 6), child: child),
            DecoratedBox(
              decoration: BoxDecoration(
                color: theme.colorScheme.surface.withValues(alpha: 0.88),
                borderRadius: .circular(999),
              ),
              child: Padding(
                padding: const .symmetric(horizontal: 10, vertical: 4),
                child: Text('Spoiler hidden · tap to reveal', style: theme.textTheme.labelMedium),
              ),
            ),
          ],
        ),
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
