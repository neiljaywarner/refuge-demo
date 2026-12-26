import 'package:flutter/material.dart';
import 'package:refuge_core/refuge_core.dart';

import 'demo_keys.dart';
import 'kpop_club_preset_extras.dart';

/// Demo-only Member vs Organizer preview. This is not sign-in or real auth.
enum DemoPreviewRole {
  /// Clean first-time visitor view with organizer controls absent.
  member,

  /// Demo preview of organizer moderation tools.
  organizer,
}

/// In-memory moderation preview for the current preset session (`#212`).
class DemoModerationPreview {
  /// Starts in [DemoPreviewRole.member] so first paint stays the clean member view.
  DemoPreviewRole role = .member;

  final Set<String> _hiddenPostIds = <String>{};

  /// Whether the active space is paused in this demo preview.
  bool spacePaused = false;

  /// True only while the Organizer preview is selected.
  bool get isOrganizer => role == .organizer;

  /// Number of posts currently hidden in this preview session.
  int get hiddenCount => _hiddenPostIds.length;

  /// Whether [id] is hidden from both Organizer and Member feeds.
  bool isPostHidden(String id) => _hiddenPostIds.contains(id);

  /// Members cannot post while the active space is paused.
  bool get membersCanPost => !spacePaused;

  /// Posts that remain visible after organizer hide actions.
  List<DemoPost> visiblePosts(Iterable<DemoPost> posts) => [
    for (final post in posts)
      if (!_hiddenPostIds.contains(post.id)) post,
  ];

  /// Selects the Member or Organizer demo preview.
  void setRole(DemoPreviewRole next) => role = next;

  /// Hides [id] from the feed until [restoreHidden] runs.
  void hidePost(String id) => _hiddenPostIds.add(id);

  /// Restores every hidden post in this preview session.
  void restoreHidden() => _hiddenPostIds.clear();

  /// Pauses or resumes the active space.
  void togglePause() => spacePaused = !spacePaused;

  /// Clears role, hidden posts, and pause state for a preset change.
  void reset() {
    role = .member;
    _hiddenPostIds.clear();
    spacePaused = false;
  }
}

/// Header chrome for the Member / Organizer demo preview.
class DemoModerationHeader extends StatelessWidget {
  /// Creates the invite-only badge, role switch, and optional pause chrome.
  const DemoModerationHeader({super.key, required this.preview, required this.onChanged});

  /// Current preview state.
  final DemoModerationPreview preview;

  /// Rebuilds the shell after a preview mutation.
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: .start,
    children: [
      DemoRoleSwitch(
        role: preview.role,
        onChanged: (role) {
          preview.setRole(role);
          onChanged();
        },
      ),
      if (preview.spacePaused) ...[const SizedBox(height: 4), const PausedSpaceBanner()],
      if (preview.isOrganizer) OrganizerSpaceControls(preview: preview, onChanged: onChanged),
    ],
  );
}

/// Subtle private-club badge for the club or space header.
class InviteOnlyBadge extends StatelessWidget {
  /// Creates the calm Invite-only badge.
  const InviteOnlyBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const .symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: .circular(999),
      ),
      child: Text('Invite-only', style: theme.textTheme.labelSmall),
    );
  }
}

/// Clearly labeled demo preview switch. Never a fake sign-in control.
class DemoRoleSwitch extends StatelessWidget {
  /// Creates the Member / Organizer demo preview switch.
  const DemoRoleSwitch({super.key, required this.role, required this.onChanged});

  /// Currently selected preview role.
  final DemoPreviewRole role;

  /// Called when the visitor picks Member or Organizer.
  final ValueChanged<DemoPreviewRole> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final starlight = context.findAncestorWidgetOfExactType<KpopStarlightBanner>() != null;
    return Column(
      key: DemoKeys.roleSwitch,
      crossAxisAlignment: .start,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 4,
          crossAxisAlignment: .center,
          children: [
            const InviteOnlyBadge(key: DemoKeys.inviteOnlyBadge),
            Text('View as: Member | Organizer · Demo preview', style: theme.textTheme.labelSmall),
          ],
        ),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            _roleChip(
              key: DemoKeys.roleMember,
              label: 'Member',
              selected: role == .member,
              starlight: starlight,
              onSelected: () => onChanged(.member),
            ),
            _roleChip(
              key: DemoKeys.roleOrganizer,
              label: 'Organizer',
              selected: role == .organizer,
              starlight: starlight,
              onSelected: () => onChanged(.organizer),
            ),
          ],
        ),
      ],
    );
  }

  Widget _roleChip({
    required Key key,
    required String label,
    required bool selected,
    required bool starlight,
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
      backgroundColor: starlight ? kKpopStarlightChipIdleFill : null,
      selectedColor: starlight ? kKpopStarlightChipSelectedFill : null,
      checkmarkColor: starlight ? kKpopStarlightChipSelectedInk : null,
      labelStyle: starlight ? TextStyle(color: ink) : null,
      side: starlight
          ? BorderSide(
              color: selected ? kKpopStarlightChipSelectedFill : kKpopStarlightChipIdleBorder,
            )
          : null,
    );
  }
}

/// Calm banner shown in both views while the active space is paused.
class PausedSpaceBanner extends StatelessWidget {
  /// Creates the paused-space banner.
  const PausedSpaceBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      'Space paused by organizer · Demo preview',
      key: DemoKeys.pausedSpaceBanner,
      style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.primary),
    );
  }
}

/// Organizer-only pause / resume and hidden-post restore controls.
class OrganizerSpaceControls extends StatelessWidget {
  /// Creates organizer pause and restore controls for the demo preview.
  const OrganizerSpaceControls({super.key, required this.preview, required this.onChanged});

  /// Current preview state.
  final DemoModerationPreview preview;

  /// Rebuilds the shell after a preview mutation.
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 6,
    crossAxisAlignment: .center,
    children: [
      TextButton(
        key: DemoKeys.pauseSpaceToggle,
        style: TextButton.styleFrom(visualDensity: .compact, tapTargetSize: .shrinkWrap),
        onPressed: () {
          preview.togglePause();
          onChanged();
        },
        child: Text(preview.spacePaused ? 'Resume space' : 'Pause space'),
      ),
      if (preview.hiddenCount > 0)
        ActionChip(
          key: DemoKeys.restoreHiddenPosts,
          label: Text('${preview.hiddenCount} hidden · Restore'),
          onPressed: () {
            preview.restoreHidden();
            onChanged();
          },
        ),
    ],
  );
}

/// Member-facing composer replacement while the active space is paused.
class PausedComposerNotice extends StatelessWidget {
  /// Creates the calm paused-composer notice.
  const PausedComposerNotice({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      key: DemoKeys.pausedComposerNotice,
      elevation: 0,
      color: theme.colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const .all(12),
        child: Text(
          'This space is paused. New posts stay closed until an organizer resumes it. '
          'Demo preview.',
          style: theme.textTheme.bodyMedium,
        ),
      ),
    );
  }
}

/// Organizer-only hide action kept off the Member widget tree.
class HidePostButton extends StatelessWidget {
  /// Creates a subtle Hide post action for [postId].
  const HidePostButton({super.key, required this.postId, required this.onHide});

  /// Post identifier hidden by this action.
  final String postId;

  /// Hides the post from Organizer and Member feeds.
  final VoidCallback onHide;

  @override
  Widget build(BuildContext context) => Align(
    alignment: .centerRight,
    child: TextButton(
      key: DemoKeys.hidePost(postId),
      style: TextButton.styleFrom(visualDensity: .compact, tapTargetSize: .shrinkWrap),
      onPressed: onHide,
      child: const Text('Hide post'),
    ),
  );
}
