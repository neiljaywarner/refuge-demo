// Keep the Flutter SDK import for compatibility with older Flutter releases.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:refuge_core/refuge_core.dart';

/// Stable widget keys and Maestro semantic identifiers exposed by [RhythmHeroCard] (`#165`).
abstract final class RhythmHeroCardKeys {
  /// Semantic identifier for the primary RSVP / claim-spot button.
  static const primaryActionId = 'rhythm-hero-primary-action';

  /// Semantic identifier for the optional 1-tap Join Call button.
  static const joinCallId = 'rhythm-hero-join-call';

  /// Primary RSVP / claim-spot button key (Patrol).
  static const primaryAction = ValueKey<String>(primaryActionId);

  /// Optional 1-tap Join Call button key (Patrol).
  static const joinCall = ValueKey<String>(joinCallId);

  /// Semantic identifier for a resource link chip disambiguated by [index] and [label].
  static String linkChipId(int index, String label) => 'rhythm-hero-link-$index-$label';

  /// Resource link chip key disambiguated by [index] and [label] so duplicate labels never collide.
  static ValueKey<String> linkChip(int index, String label) => .new(linkChipId(index, label));

  /// Semantic identifier for a selectable pace/tee/wave slot chip for [id].
  static String slotChipId(String id) => 'rhythm-hero-slot-$id';

  /// Selectable pace/tee/wave slot chip key for [id] (Patrol).
  static ValueKey<String> slotChip(String id) => .new(slotChipId(id));
}

/// Selectable pace-group or tee-time slot rendered inside [RhythmHeroCard].
final class RhythmSlotOption {
  /// Creates a [RhythmSlotOption].
  const RhythmSlotOption({
    required this.id,
    required this.label,
    this.spotsRemaining,
    this.selected = false,
  });

  /// Stable slot identifier.
  final String id;

  /// Visible slot caption such as `08:30` or `9:00 min/mi`.
  final String label;

  /// Remaining spots when capped (`0` disables selection); null when uncapped.
  final int? spotsRemaining;

  /// Whether this slot is currently selected by the member.
  final bool selected;

  /// Whether no spots remain in this slot.
  bool get isFull => spotsRemaining != null && spotsRemaining! <= 0;

  /// Human-readable chip label including capacity when capped.
  String get chipLabel => chipLabelWith();

  /// Chip label using [spotsSuffix] for remaining capacity (`left` by default).
  String chipLabelWith([String spotsSuffix = 'left']) => switch (spotsRemaining) {
    null => label,
    <= 0 => '$label · Full',
    final count => '$label · $count $spotsSuffix',
  };
}

/// Shared rhythm-first home hero card pinned above the community feed (`#158`, `#165`).
class RhythmHeroCard extends StatelessWidget {
  /// Creates a [RhythmHeroCard] driven by a [WeeklyRhythmConfig].
  const RhythmHeroCard({
    required this.config,
    super.key,
    this.now,
    this.onPrimaryAction,
    this.onJoinCall,
    this.onOpenLink,
    this.slotOptions = const [],
    this.onSelectSlot,
    this.rsvpConfirmed = false,
    this.scheduleLabel,
    this.slotHeading,
    this.slotSpotsSuffix = 'left',
    this.selectedSlotConfirmationPrefix,
    this.rsvpConfirmedLabel = 'Going',
    this.kindBadgeLabel,
    this.linkIcon = Icons.open_in_new_rounded,
    this.useLocalTime = false,
  });

  /// Formats [utcSession] as a friendly 12-hour day/time string.
  ///
  /// When [utcOffset] is provided, shifts from UTC using that fixed offset for
  /// deterministic tests; otherwise converts to the device's local timezone.
  static String formatSessionLocal(
    DateTime utcSession, {
    Duration? utcOffset,
    String? timeZoneLabel,
  }) {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final dt = utcOffset == null ? utcSession.toLocal() : utcSession.toUtc().add(utcOffset);
    final day = days[dt.weekday - 1];
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    final hour12 = switch (dt.hour % 12) {
      0 => 12,
      final h => h,
    };
    final minute = dt.minute.toString().padLeft(2, '0');
    final suffix = timeZoneLabel == null || timeZoneLabel.trim().isEmpty
        ? ''
        : ' ${timeZoneLabel.trim()}';
    return 'Next: $day · $hour12:$minute $period$suffix';
  }

  /// Declarative weekly rhythm configuration from `refuge_core`.
  final WeeklyRhythmConfig config;

  /// Optional UTC anchor for deterministic schedule calculation in tests.
  final DateTime? now;

  /// Invoked when the member taps the primary RSVP / booking action.
  final VoidCallback? onPrimaryAction;

  /// Invoked when the member taps the 1-tap weekly call slot button.
  final VoidCallback? onJoinCall;

  /// Invoked when the member taps a study or resource link chip.
  final ValueChanged<RhythmLink>? onOpenLink;

  /// Optional pace-group RSVP or capped tee-sheet slots.
  final List<RhythmSlotOption> slotOptions;

  /// Invoked when a non-full slot option is selected.
  final ValueChanged<RhythmSlotOption>? onSelectSlot;

  /// Whether the primary RSVP action is already confirmed.
  final bool rsvpConfirmed;

  /// Optional schedule pill override. Defaults to `Next: Thu · 19:00 UTC`.
  final String? scheduleLabel;

  /// Optional heading above selectable slots.
  final String? slotHeading;

  /// Capacity suffix for capped slots. Defaults to `left`.
  final String slotSpotsSuffix;

  /// When set, shows `$prefix: <slot label>` after a slot is selected.
  final String? selectedSlotConfirmationPrefix;

  /// Label for the primary action after RSVP. Defaults to `Going`.
  final String rsvpConfirmedLabel;

  /// Optional kind-badge override. Defaults to the shared kind label.
  final String? kindBadgeLabel;

  /// Icon for resource link chips. Defaults to open-in-new.
  final IconData linkIcon;

  /// When `true` and [scheduleLabel] is omitted, formats the next session in
  /// the visitor's local 12-hour clock instead of raw `UTC`.
  final bool useLocalTime;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final nextSession = config.nextSessionUtc(now ?? .now().toUtc());
    final resolvedSchedule =
        scheduleLabel ??
        (useLocalTime ? formatSessionLocal(nextSession) : _formatSessionUtc(nextSession));
    final badgeLabel = kindBadgeLabel ?? _kindLabel(config.kind);
    RhythmSlotOption? selectedSlot;
    for (final slot in slotOptions) {
      if (slot.selected) selectedSlot = slot;
    }

    return Semantics(
      container: true,
      label: '$badgeLabel: ${config.title}. $resolvedSchedule.',
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: .circular(16),
          side: .new(color: colors.outlineVariant),
        ),
        child: Padding(
          padding: const .all(16),
          child: Column(
            crossAxisAlignment: .stretch,
            mainAxisSize: .min,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: .spaceBetween,
                crossAxisAlignment: .center,
                children: [
                  _KindBadge(kind: config.kind, label: badgeLabel),
                  _SchedulePill(label: resolvedSchedule),
                ],
              ),
              const SizedBox(height: 12),
              Text(config.title, style: theme.textTheme.titleLarge),
              const SizedBox(height: 6),
              Text(
                config.summary,
                style: theme.textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
              ),
              if (config.links.isNotEmpty) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (var i = 0; i < config.links.length; i++)
                      Semantics(
                        identifier: RhythmHeroCardKeys.linkChipId(i, config.links[i].label),
                        child: ActionChip(
                          key: RhythmHeroCardKeys.linkChip(i, config.links[i].label),
                          avatar: Icon(linkIcon, size: 16),
                          label: Text(config.links[i].label),
                          onPressed: onOpenLink == null ? null : () => onOpenLink!(config.links[i]),
                        ),
                      ),
                  ],
                ),
              ],
              if (slotOptions.isNotEmpty) ...[
                const SizedBox(height: 12),
                if (slotHeading != null) ...[
                  Text(slotHeading!, style: theme.textTheme.labelLarge),
                  const SizedBox(height: 8),
                ],
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final slot in slotOptions)
                      Semantics(
                        identifier: RhythmHeroCardKeys.slotChipId(slot.id),
                        button: true,
                        selected: slot.selected,
                        enabled: !slot.isFull && onSelectSlot != null,
                        child: Tooltip(
                          message: slot.isFull
                              ? 'Slot is full'
                              : slot.chipLabelWith(slotSpotsSuffix),
                          child: ChoiceChip(
                            key: RhythmHeroCardKeys.slotChip(slot.id),
                            label: Text(slot.chipLabelWith(slotSpotsSuffix)),
                            selected: slot.selected,
                            onSelected: slot.isFull || onSelectSlot == null
                                ? null
                                : (_) => onSelectSlot!(slot),
                          ),
                        ),
                      ),
                  ],
                ),
                if (selectedSlot != null && selectedSlotConfirmationPrefix != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    '$selectedSlotConfirmationPrefix: ${selectedSlot.label}',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ],
              if (onPrimaryAction != null || (config.callRoomId != null && onJoinCall != null)) ...[
                const SizedBox(height: 14),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    if (onPrimaryAction != null)
                      Semantics(
                        identifier: RhythmHeroCardKeys.primaryActionId,
                        button: true,
                        selected: rsvpConfirmed,
                        child: FilledButton.icon(
                          key: RhythmHeroCardKeys.primaryAction,
                          onPressed: onPrimaryAction,
                          icon: Icon(
                            rsvpConfirmed ? Icons.check_circle_outline : Icons.event_available,
                          ),
                          label: Text(rsvpConfirmed ? rsvpConfirmedLabel : config.ctaLabel),
                        ),
                      ),
                    if (config.callRoomId != null && onJoinCall != null)
                      Semantics(
                        identifier: RhythmHeroCardKeys.joinCallId,
                        child: OutlinedButton.icon(
                          key: RhythmHeroCardKeys.joinCall,
                          onPressed: onJoinCall,
                          icon: const Icon(Icons.videocam_outlined),
                          label: const Text('Join Call'),
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _KindBadge extends StatelessWidget {
  const _KindBadge({required this.kind, required this.label});

  final WeeklyRhythmKind kind;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      padding: const .symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: colors.primaryContainer, borderRadius: .circular(999)),
      child: Row(
        mainAxisSize: .min,
        children: [
          Icon(_kindIcon(kind), size: 16, color: colors.onPrimaryContainer),
          const SizedBox(width: 6),
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(color: colors.onPrimaryContainer),
          ),
        ],
      ),
    );
  }
}

class _SchedulePill extends StatelessWidget {
  const _SchedulePill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Row(
      mainAxisSize: .min,
      children: [
        Icon(Icons.schedule_outlined, size: 16, color: colors.onSurfaceVariant),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(color: colors.onSurfaceVariant),
          ),
        ),
      ],
    );
  }
}

IconData _kindIcon(WeeklyRhythmKind kind) => switch (kind) {
  .studyEpisode => Icons.menu_book_outlined,
  .paceSchedule => Icons.directions_run_outlined,
  .teeSheet => Icons.golf_course_outlined,
  .watchParty => Icons.live_tv_outlined,
};

String _kindLabel(WeeklyRhythmKind kind) => switch (kind) {
  .studyEpisode => 'Study Episode',
  .paceSchedule => 'Pace Groups',
  .teeSheet => 'Tee Sheet',
  .watchParty => 'Watch Party',
};

String _formatSessionUtc(DateTime dt) {
  const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  final day = days[dt.weekday - 1];
  final hour = dt.hour.toString().padLeft(2, '0');
  final minute = dt.minute.toString().padLeft(2, '0');
  return 'Next: $day · $hour:$minute UTC';
}
