// Keep the Flutter SDK import for compatibility with older Flutter releases.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Stable keys and Maestro `Semantics.identifier` values for [OrganizerSpotlightCard] (`#212`).
abstract final class OrganizerSpotlightKeys {
  /// Root card container.
  static const card = ValueKey<String>('organizer-spotlight-card');

  /// Organizer-only edit host note action.
  static const editNote = ValueKey<String>('organizer-spotlight-edit-note');

  /// Calm mood check-in chip key for [id].
  static ValueKey<String> moodChip(String id) => .new('organizer-spotlight-mood-$id');

  /// Maestro identifier matching [editNote].
  static const editNoteIdentifier = 'organizer-spotlight-edit-note';

  /// Maestro identifier matching [moodChip].
  static String moodChipIdentifier(String id) => 'organizer-spotlight-mood-$id';
}

/// Calm reaction check-in option displayed inside [OrganizerSpotlightCard].
@immutable
final class SpotlightMoodOption {
  /// Creates a [SpotlightMoodOption].
  const SpotlightMoodOption({
    required this.id,
    required this.label,
    required this.count,
    this.selected = false,
  });

  /// Stable option identifier.
  final String id;

  /// Calm short label (for example `Cozy`, `Excited`, `First time`).
  final String label;

  /// Current non-competitive check-in count.
  final int count;

  /// Whether the active viewer selected this check-in option.
  final bool selected;
}

/// Calm organizer-pinned host note and reaction check-in spotlight card (`#212`).
///
/// Designed for community comeback watch-parties, study cohorts, and clubs
/// that want a warm host welcome without flashing urgency timers, noisy
/// confetti bursts, or competitive leaderboards.
class OrganizerSpotlightCard extends StatelessWidget {
  /// Creates an [OrganizerSpotlightCard].
  const OrganizerSpotlightCard({
    required this.title,
    required this.hostName,
    required this.hostNote,
    super.key,
    this.badgeLabel = 'Pinned by host',
    this.isOrganizer = false,
    this.onEditNote,
    this.moods = const [],
    this.onSelectMood,
    this.footer,
    this.checkInHeading = 'Calm check-in',
    this.moodCountSuffix = '',
  });

  /// Headline for the spotlight moment (for example `Tonight's Listening Note`).
  final String title;

  /// Display name of the host or organizer pinning this note.
  final String hostName;

  /// Warm, spoiler-free welcome message from the organizer.
  final String hostNote;

  /// Compact badge label shown above the headline.
  final String badgeLabel;

  /// Whether the current viewer has organizer privileges to edit the host note.
  final bool isOrganizer;

  /// Invoked when an organizer taps `Edit note`. Ignored when [isOrganizer] is `false`.
  final VoidCallback? onEditNote;

  /// Optional calm reaction check-in chips.
  final List<SpotlightMoodOption> moods;

  /// Optional callback invoked when a viewer taps a mood check-in chip.
  final ValueChanged<SpotlightMoodOption>? onSelectMood;

  /// Optional tenant extra rendered inside the card below the check-in chips.
  final Widget? footer;

  /// Heading above mood chips. Defaults to `Calm check-in`.
  final String checkInHeading;

  /// Optional suffix after the mood count, such as ` fans`.
  final String moodCountSuffix;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final canEdit = isOrganizer && onEditNote != null;

    return Card(
      key: OrganizerSpotlightKeys.card,
      elevation: 0,
      color: colors.secondaryContainer.withValues(alpha: 0.45),
      shape: RoundedRectangleBorder(
        borderRadius: .circular(14),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const .all(14),
        child: Column(
          crossAxisAlignment: .start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: .spaceBetween,
              crossAxisAlignment: .center,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: .circular(999),
                  ),
                  child: Padding(
                    padding: const .symmetric(horizontal: 10, vertical: 4),
                    child: Row(
                      mainAxisSize: .min,
                      children: [
                        Icon(Icons.push_pin_outlined, size: 14, color: colors.onPrimaryContainer),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            badgeLabel,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colors.onPrimaryContainer,
                              fontWeight: .w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (canEdit)
                  Semantics(
                    identifier: OrganizerSpotlightKeys.editNoteIdentifier,
                    button: true,
                    label: 'Edit host note',
                    child: TextButton.icon(
                      key: OrganizerSpotlightKeys.editNote,
                      onPressed: onEditNote,
                      icon: const Icon(Icons.edit_outlined, size: 16),
                      label: const Text('Edit note'),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(title, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(hostNote, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 6),
            Text(
              'From $hostName',
              style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
            ),
            if (moods.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                checkInHeading,
                style: theme.textTheme.labelMedium?.copyWith(color: colors.onSurfaceVariant),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final mood in moods)
                    Semantics(
                      identifier: OrganizerSpotlightKeys.moodChipIdentifier(mood.id),
                      selected: mood.selected,
                      child: FilterChip(
                        key: OrganizerSpotlightKeys.moodChip(mood.id),
                        label: Text('${mood.label} · ${mood.count}$moodCountSuffix'),
                        selected: mood.selected,
                        onSelected: onSelectMood == null ? null : (_) => onSelectMood!(mood),
                      ),
                    ),
                ],
              ),
            ],
            if (footer != null) ...[const SizedBox(height: 10), footer!],
          ],
        ),
      ),
    );
  }
}
