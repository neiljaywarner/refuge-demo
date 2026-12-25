// Keep the Flutter SDK import for compatibility with older Flutter releases.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:refuge_core/refuge_core.dart';

/// Stable widget keys exposed by [RhythmHeroCard] for Patrol and Maestro tests (`#165`).
abstract final class RhythmHeroCardKeys {
  /// Primary RSVP / claim-spot button key.
  static const primaryAction = ValueKey<String>('rhythm-hero-primary-action');

  /// Optional 1-tap Join Call button key.
  static const joinCall = ValueKey<String>('rhythm-hero-join-call');

  /// Resource link chip key for [label].
  static ValueKey<String> linkChip(String label) => .new('rhythm-hero-link-$label');

  /// Selectable pace/tee/wave slot chip key for [id].
  static ValueKey<String> slotChip(String id) => .new('rhythm-hero-slot-$id');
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
  String get chipLabel => switch (spotsRemaining) {
    null => label,
    <= 0 => '$label · Full',
    final count => '$label · $count left',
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
  });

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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final nextSession = config.nextSessionUtc(now ?? .now().toUtc());
    final scheduleLabel = _formatSessionUtc(nextSession);

    return Semantics(
      container: true,
      label: '${_kindLabel(config.kind)}: ${config.title}. $scheduleLabel.',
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
                  _KindBadge(kind: config.kind),
                  _SchedulePill(label: scheduleLabel),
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
                    for (final link in config.links)
                      ActionChip(
                        key: RhythmHeroCardKeys.linkChip(link.label),
                        avatar: const Icon(Icons.open_in_new_rounded, size: 16),
                        label: Text(link.label),
                        onPressed: onOpenLink == null ? null : () => onOpenLink!(link),
                      ),
                  ],
                ),
              ],
              if (slotOptions.isNotEmpty) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final slot in slotOptions)
                      ChoiceChip(
                        key: RhythmHeroCardKeys.slotChip(slot.id),
                        label: Text(slot.chipLabel),
                        selected: slot.selected,
                        onSelected: slot.isFull || onSelectSlot == null
                            ? null
                            : (_) => onSelectSlot!(slot),
                      ),
                  ],
                ),
              ],
              if (onPrimaryAction != null || (config.callRoomId != null && onJoinCall != null)) ...[
                const SizedBox(height: 14),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    if (onPrimaryAction != null)
                      FilledButton.icon(
                        key: RhythmHeroCardKeys.primaryAction,
                        onPressed: onPrimaryAction,
                        icon: Icon(
                          rsvpConfirmed ? Icons.check_circle_outline : Icons.event_available,
                        ),
                        label: Text(rsvpConfirmed ? 'Going' : config.ctaLabel),
                      ),
                    if (config.callRoomId != null && onJoinCall != null)
                      OutlinedButton.icon(
                        key: RhythmHeroCardKeys.joinCall,
                        onPressed: onJoinCall,
                        icon: const Icon(Icons.videocam_outlined),
                        label: const Text('Join Call'),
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
  const _KindBadge({required this.kind});

  final WeeklyRhythmKind kind;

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
            _kindLabel(kind),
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
