import 'package:flutter/material.dart';

import 'demo_keys.dart';

/// Perspective options highlighted inside the guided evaluator tour.
enum GuidedTourPerspective {
  /// Clean everyday member view.
  member,

  /// Organizer moderation and pause controls.
  organizer,

  /// Safety-first member view with spoilers hidden and DM guardrails highlighted.
  parentSafety,
}

/// Lightweight, 1-tap dismissible 3-step onboarding tour for first-time evaluators (`#264`).
class GuidedDemoTourCard extends StatefulWidget {
  /// Creates a guided tour card wired to the shell's Organizer / Member preview role.
  const GuidedDemoTourCard({
    super.key,
    required this.isOrganizer,
    required this.onSetOrganizer,
    this.requiresMutualDmOptIn = false,
    this.onSelectParentSafety,
    this.initiallyExpanded = false,
  });

  /// Whether the Organizer preview is currently active.
  final bool isOrganizer;

  /// Updates the shell's Organizer (`true`) or Member (`false`) preview role.
  final ValueChanged<bool> onSetOrganizer;

  /// Whether the active preset enforces mutual opt-in for direct messages.
  final bool requiresMutualDmOptIn;

  /// Optional callback invoked when the evaluator picks Parent / Safety.
  final VoidCallback? onSelectParentSafety;

  /// Starts expanded when true. Defaults to false so first paint stays calm and compact.
  final bool initiallyExpanded;

  @override
  State<GuidedDemoTourCard> createState() => _GuidedDemoTourCardState();
}

class _GuidedDemoTourCardState extends State<GuidedDemoTourCard> {
  bool _dismissed = false;
  late bool _expanded = widget.initiallyExpanded;
  int _stepIndex = 0;
  bool _parentSafetySelected = false;

  GuidedTourPerspective get _activePerspective =>
      widget.isOrganizer ? .organizer : (_parentSafetySelected ? .parentSafety : .member);

  void _dismiss() => setState(() => _dismissed = true);

  void _selectPerspective(GuidedTourPerspective perspective) {
    setState(() => _parentSafetySelected = perspective == .parentSafety);
    switch (perspective) {
      case .member:
        widget.onSetOrganizer(false);
      case .organizer:
        widget.onSetOrganizer(true);
      case .parentSafety:
        widget.onSetOrganizer(false);
        widget.onSelectParentSafety?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_dismissed) return const SizedBox.shrink();
    if (!_expanded) return _buildCollapsedTrigger();
    return _buildExpandedCard(context);
  }

  Widget _buildCollapsedTrigger() => Wrap(
    spacing: 8,
    runSpacing: 4,
    crossAxisAlignment: .center,
    children: [
      ActionChip(
        key: DemoKeys.tourTrigger,
        visualDensity: .compact,
        materialTapTargetSize: .shrinkWrap,
        avatar: const Icon(Icons.explore_outlined, size: 16),
        label: const Text('Take 30-sec tour'),
        onPressed: () => setState(() => _expanded = true),
      ),
      IconButton(
        key: DemoKeys.tourDismiss,
        tooltip: 'Dismiss tour',
        visualDensity: .compact,
        constraints: const BoxConstraints(),
        padding: const .all(4),
        icon: const Icon(Icons.close, size: 16),
        onPressed: _dismiss,
      ),
    ],
  );

  Widget _buildExpandedCard(BuildContext context) {
    final theme = Theme.of(context);
    final (title, body) = switch (_stepIndex) {
      0 => (
        'Organized Spaces & Weekly Rhythm',
        'Calm topic spaces and a predictable weekly gathering replace endless noisy '
            'group-chat scroll.',
      ),
      1 => (
        'Invite-Only Entry & Roles',
        'Server-enforced invite-only entry with clear Member, Organizer, and Parent / Safety '
            'views.',
      ),
      _ => (
        'Family Safety & Moderation',
        'Spoiler guards, one-tap post reporting, and a transparent organizer audit log keep '
            'communities welcoming.',
      ),
    };
    final active = _activePerspective;
    return Card(
      key: DemoKeys.tourCard,
      elevation: 0,
      color: theme.colorScheme.secondaryContainer.withValues(alpha: 0.45),
      shape: RoundedRectangleBorder(
        borderRadius: .circular(12),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const .all(12),
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Quick tour · Step ${_stepIndex + 1} of 3',
                    style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.primary),
                  ),
                ),
                IconButton(
                  key: DemoKeys.tourDismiss,
                  tooltip: 'Dismiss tour',
                  visualDensity: .compact,
                  constraints: const BoxConstraints(),
                  padding: const .all(4),
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: _dismiss,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(title, style: theme.textTheme.titleSmall),
            const SizedBox(height: 4),
            Text(body, style: theme.textTheme.bodySmall),
            if (_stepIndex == 1) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  ChoiceChip(
                    key: DemoKeys.tourRoleMember,
                    visualDensity: .compact,
                    materialTapTargetSize: .shrinkWrap,
                    label: const Text('Member'),
                    selected: active == .member,
                    onSelected: (_) => _selectPerspective(.member),
                  ),
                  ChoiceChip(
                    key: DemoKeys.tourRoleOrganizer,
                    visualDensity: .compact,
                    materialTapTargetSize: .shrinkWrap,
                    label: const Text('Organizer'),
                    selected: active == .organizer,
                    onSelected: (_) => _selectPerspective(.organizer),
                  ),
                  ChoiceChip(
                    key: DemoKeys.tourRoleParentSafety,
                    visualDensity: .compact,
                    materialTapTargetSize: .shrinkWrap,
                    label: const Text('Parent / Safety'),
                    selected: active == .parentSafety,
                    onSelected: (_) => _selectPerspective(.parentSafety),
                  ),
                ],
              ),
              if (active == .parentSafety) ...[
                const SizedBox(height: 6),
                Text(
                  widget.requiresMutualDmOptIn
                      ? 'Parent / Safety view: spoilers stay blurred, DMs require mutual member '
                            'opt-in, and any post can be reported.'
                      : 'Parent / Safety view: spoilers stay blurred, DMs use an open policy in '
                            'this preset, and any post can be reported.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: .spaceBetween,
              crossAxisAlignment: .center,
              children: [
                if (_stepIndex > 0)
                  TextButton(
                    key: DemoKeys.tourBack,
                    onPressed: () => setState(() => _stepIndex--),
                    child: const Text('Back'),
                  )
                else
                  const SizedBox.shrink(),
                if (_stepIndex < 2)
                  FilledButton.tonal(
                    key: DemoKeys.tourNext,
                    onPressed: () => setState(() => _stepIndex++),
                    child: const Text('Next'),
                  )
                else
                  FilledButton(
                    key: DemoKeys.tourDone,
                    onPressed: _dismiss,
                    child: const Text('Done'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
