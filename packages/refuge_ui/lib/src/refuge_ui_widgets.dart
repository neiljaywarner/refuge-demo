// Keep the Flutter SDK import for compatibility with older Flutter releases.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Visual ergonomics matching Refuge's calm-accessibility and low-stimulation
/// color palettes.
enum SensoryMode {
  /// Crisp high-clarity light theme.
  clean('Clean Light', Icons.wb_sunny_outlined),

  /// Soft sage green palette designed for low visual fatigue.
  sage('Calm Sage', Icons.spa_outlined),

  /// Muted charcoal palette meeting WCAG 1.4.11 contrast targets.
  charcoal('Monastic Dark', Icons.dark_mode_outlined),

  /// Maximum-contrast black and amber accessibility theme.
  contrast('High Contrast', Icons.contrast_rounded);

  const SensoryMode(this.label, this.icon);

  /// Human-readable display label.
  final String label;

  /// Representative Material icon for theme pickers.
  final IconData icon;

  /// Resolves a [SensoryMode] from [raw] name, defaulting to [SensoryMode.sage].
  static SensoryMode fromName(String? raw) =>
      SensoryMode.values.firstWhere((mode) => mode.name == raw, orElse: () => .sage);

  /// Returns the next [SensoryMode] in cycle order.
  SensoryMode nextMode() => SensoryMode.values[(index + 1) % SensoryMode.values.length];
}

/// Calm Monastic Dark palette values clearing WCAG 1.4.11 (3:1) contrast.
abstract final class MonasticChrome {
  /// Subtle elevated control fill on dark surfaces.
  static const Color controlFill = Color(0xFF2C333A);

  /// High-clarity control border for dark surfaces.
  static const Color controlBorder = Color(0xFF738394);

  /// Selected chip/card background tint.
  static const Color selectedFill = Color(0xFF27382E);

  /// Primary text label color for dark surfaces.
  static const Color label = Color(0xFFE2E8F0);
}

/// Factory returning Material 3 [ThemeData] for each [SensoryMode].
abstract final class SensoryThemeData {
  /// Builds the [ThemeData] corresponding to [mode].
  static ThemeData getTheme(SensoryMode mode) => switch (mode) {
    .clean => ThemeData(
      useMaterial3: true,
      brightness: .light,
      scaffoldBackgroundColor: const Color(0xFFFFFFFF),
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF2563EB),
        surface: const Color(0xFFFAFAFA),
      ),
      cardColor: Colors.white,
      dividerColor: const Color(0xFFE2E8F0),
    ),
    .sage => ThemeData(
      useMaterial3: true,
      brightness: .light,
      scaffoldBackgroundColor: const Color(0xFFF4F7F5),
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF4A7C59),
        surface: const Color(0xFFE6ECE8),
        primary: const Color(0xFF4A7C59),
      ),
      cardColor: Colors.white,
      dividerColor: const Color(0xFFDDE5E0),
    ),
    .charcoal => ThemeData(
      useMaterial3: true,
      brightness: .dark,
      scaffoldBackgroundColor: const Color(0xFF1A1D20),
      colorScheme: const ColorScheme.dark(
        primary: Color(0xFF8CD4A2),
        onPrimary: Color(0xFF0F1A12),
        primaryContainer: Color(0xFF233829),
        onPrimaryContainer: Color(0xFFC7EBCF),
        secondary: Color(0xFF8CD4A2),
        onSecondary: Color(0xFF0F1A12),
        secondaryContainer: Color(0xFF27382E),
        onSecondaryContainer: Color(0xFFE2E8F0),
        surface: Color(0xFF24282D),
        onSurface: Color(0xFFF1F5F9),
        outline: Color(0xFF6B7885),
        outlineVariant: Color(0xFF4A5560),
      ),
      cardColor: const Color(0xFF24282D),
      dividerColor: const Color(0xFF3E4752),
      chipTheme: const ChipThemeData(
        backgroundColor: MonasticChrome.controlFill,
        selectedColor: MonasticChrome.selectedFill,
        side: BorderSide(color: MonasticChrome.controlBorder),
        labelStyle: TextStyle(color: MonasticChrome.label, fontSize: 12, fontWeight: .w500),
      ),
    ),
    .contrast => ThemeData(
      useMaterial3: true,
      brightness: .dark,
      scaffoldBackgroundColor: Colors.black,
      colorScheme: const ColorScheme.dark(
        primary: Color(0xFFFFEB3B),
        onPrimary: Colors.black,
        secondary: Color(0xFFFFEB3B),
        onSecondary: Colors.black,
        secondaryContainer: Color(0xFF2B2600),
        onSecondaryContainer: Color(0xFFFFEB3B),
        surface: Color(0xFF0F0F0F),
        onSurface: Colors.white,
      ),
      cardColor: Colors.black,
      dividerColor: Colors.white,
    ),
  };
}

/// Honest connection and synchronization state surfaced by [LiveSyncStatusChip].
enum SyncHealthState {
  /// Connected and up to date with the remote sync stream.
  live,

  /// Actively uploading queued outbox operations or downloading updates.
  syncing,

  /// Intentionally offline or unable to reach the sync service.
  offline,
}

/// Compact pill communicating real local-first connectivity and pending queue count.
class LiveSyncStatusChip extends StatelessWidget {
  /// Creates a [LiveSyncStatusChip].
  const LiveSyncStatusChip({super.key, required this.state, this.pendingCount = 0, this.onTap});

  /// Current connectivity/sync state.
  final SyncHealthState state;

  /// Number of queued local outbox operations awaiting upload.
  final int pendingCount;

  /// Optional tap callback, e.g. to open diagnostics or toggle offline mode.
  final VoidCallback? onTap;

  String get _label => switch (state) {
    .live => pendingCount > 0 ? 'Live · $pendingCount queued' : 'Live · Synced',
    .syncing => pendingCount > 0 ? 'Syncing ($pendingCount)...' : 'Syncing...',
    .offline => pendingCount > 0 ? 'Offline · $pendingCount queued' : 'Offline Queue',
  };

  IconData get _icon => switch (state) {
    .live => Icons.cloud_done_outlined,
    .syncing => Icons.sync_rounded,
    .offline => Icons.cloud_off_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (Color bg, Color fg) = switch (state) {
      .live => (scheme.primaryContainer, scheme.onPrimaryContainer),
      .syncing => (scheme.secondaryContainer, scheme.onSecondaryContainer),
      .offline => (scheme.errorContainer, scheme.onErrorContainer),
    };

    return Semantics(
      button: onTap != null,
      label: _label,
      child: Material(
        color: bg,
        borderRadius: .circular(999),
        child: InkWell(
          onTap: onTap,
          borderRadius: .circular(999),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const .symmetric(horizontal: 12, vertical: 8),
              child: Row(
                mainAxisSize: .min,
                children: [
                  Icon(_icon, size: 16, color: fg),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      _label,
                      overflow: .ellipsis,
                      style: Theme.of(
                        context,
                      ).textTheme.labelMedium?.copyWith(color: fg, fontWeight: .w600),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Calm header card summarizing the active community space.
class SanctuarySpaceHeader extends StatelessWidget {
  /// Creates a [SanctuarySpaceHeader].
  const SanctuarySpaceHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.trailing,
  });

  /// Primary space or community title.
  final String title;

  /// Calm explanatory subtitle.
  final String subtitle;

  /// Optional trailing action widget.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      color: theme.colorScheme.primaryContainer.withValues(alpha: 0.35),
      child: Padding(
        padding: const .all(14),
        child: Row(
          crossAxisAlignment: .start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: .start,
                children: [
                  Text(title, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(subtitle, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 12), trailing!],
          ],
        ),
      ),
    );
  }
}

/// Compact live/retrying connectivity pill for shared club sheets (`#87`).
class LiveConnectionChip extends StatelessWidget {
  /// Creates a [LiveConnectionChip].
  const LiveConnectionChip({
    super.key,
    required this.isLive,
    required this.isRetrying,
    required this.label,
    this.detail,
    this.onRetry,
  });

  /// True when the latest fetch succeeded within the freshness window.
  final bool isLive;

  /// True when the connection is stale or a poll/write attempt failed.
  final bool isRetrying;

  /// Primary status text (e.g. `Live: shared with everyone`).
  final String label;

  /// Optional secondary timestamp or context (e.g. `Last loaded 12:34:56`).
  final String? detail;

  /// Optional retry action shown when [isRetrying] is true.
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (Color bg, Color fg, Color dot) = switch ((isLive, isRetrying)) {
      (true, false) => (scheme.primaryContainer, scheme.onPrimaryContainer, scheme.primary),
      (_, true) => (scheme.errorContainer, scheme.onErrorContainer, scheme.error),
      _ => (scheme.secondaryContainer, scheme.onSecondaryContainer, scheme.secondary),
    };

    return Semantics(
      liveRegion: true,
      child: Material(
        color: bg,
        borderRadius: .circular(999),
        child: Padding(
          padding: const .symmetric(horizontal: 12, vertical: 6),
          child: Wrap(
            crossAxisAlignment: .center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Semantics(
                label: detail == null ? label : '$label · $detail',
                excludeSemantics: true,
                child: Row(
                  mainAxisSize: .min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(color: dot, shape: .circle),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        label,
                        overflow: .ellipsis,
                        style: Theme.of(
                          context,
                        ).textTheme.labelMedium?.copyWith(color: fg, fontWeight: .w600),
                      ),
                    ),
                  ],
                ),
              ),
              if (detail != null)
                ExcludeSemantics(
                  child: Text(
                    detail!,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(color: fg),
                  ),
                ),
              if (isRetrying && onRetry != null)
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: TextButton(
                    onPressed: onRetry,
                    style: TextButton.styleFrom(
                      foregroundColor: fg,
                      padding: const .symmetric(horizontal: 10, vertical: 6),
                      visualDensity: .compact,
                    ),
                    child: const Text('Retry'),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Accessible empty or offline-retry state card with a 44px+ action button.
class EmptyStateCard extends StatelessWidget {
  /// Creates an [EmptyStateCard].
  const EmptyStateCard({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  /// Leading illustration icon.
  final IconData icon;

  /// Card title.
  final String title;

  /// Explanatory copy.
  final String message;

  /// Optional retry or CTA button label.
  final String? actionLabel;

  /// Optional callback fired when the CTA button is tapped.
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      child: Padding(
        padding: const .all(20),
        child: Column(
          mainAxisSize: .min,
          children: [
            Icon(icon, size: 32, color: theme.colorScheme.primary),
            const SizedBox(height: 10),
            Text(title, textAlign: .center, style: theme.textTheme.titleSmall),
            const SizedBox(height: 6),
            Text(message, textAlign: .center, style: theme.textTheme.bodySmall),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 12),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: FilledButton.tonal(onPressed: onAction, child: Text(actionLabel!)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
