import 'dart:math' as math;

// Keep the Flutter SDK import for compatibility with older Flutter releases.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'calm_gif_preview.dart';

/// Selectable GIF or animated-text candidate rendered inside [AttachMediaSheet] (`#168`).
final class AttachMediaOption {
  /// Creates an [AttachMediaOption].
  const AttachMediaOption({
    required this.id,
    required this.title,
    required this.stillUrl,
    required this.animatedUrl,
    this.isAnimatedText = false,
  });

  /// Stable media identifier.
  final String id;

  /// Accessible description or phrase caption.
  final String title;

  /// Still preview URL shown by default.
  final String stillUrl;

  /// Animated rendition URL used when tapped to preview or attached.
  final String animatedUrl;

  /// Whether this option came from the Animate Text tab.
  final bool isAnimatedText;
}

/// Secondary media action collapsed under `More` (`#168`).
final class AttachMediaMoreAction {
  /// Creates a secondary media action.
  const AttachMediaMoreAction({required this.label, required this.icon, required this.onTap});

  /// Visible button caption (e.g. `Paste URL`, `Upload photo`, `Curated`).
  final String label;

  /// Leading icon.
  final IconData icon;

  /// Invoked when the member selects this secondary action.
  final VoidCallback onTap;
}

/// Unified two-tap Attach Media sheet with Search GIFs and Animate Text tabs (`#168`, `#156`).
///
/// Opens directly to Search GIFs and Animate Text so a member can pick media
/// in two taps or fewer, collapses secondary options under `More`, displays the
/// horizontal `Powered by GIPHY` attribution (`Key('giphy_attribution')`), and
/// respects mobile software keyboard insets without RenderFlex overflow.
class AttachMediaSheet extends StatefulWidget {
  /// Creates an [AttachMediaSheet].
  const AttachMediaSheet({
    required this.onSelect,
    super.key,
    this.gifResults = const [],
    this.animatedTextResults = const [],
    this.onSearchGifs,
    this.onAnimateText,
    this.moreActions = const [],
    this.imageBuilder,
    this.errorMessage,
  });

  /// Presents [AttachMediaSheet] inside a keyboard-safe modal bottom sheet
  /// (`isScrollControlled: true`, `useSafeArea: true`) and resolves to the
  /// selected [AttachMediaOption], or `null` if dismissed.
  static Future<AttachMediaOption?> show(
    BuildContext context, {
    List<AttachMediaOption> gifResults = const [],
    List<AttachMediaOption> animatedTextResults = const [],
    ValueChanged<String>? onSearchGifs,
    ValueChanged<String>? onAnimateText,
    List<AttachMediaMoreAction> moreActions = const [],
    CalmGifImageBuilder? imageBuilder,
    String? errorMessage,
  }) => showModalBottomSheet<AttachMediaOption>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetContext) => AttachMediaSheet(
      gifResults: gifResults,
      animatedTextResults: animatedTextResults,
      onSearchGifs: onSearchGifs,
      onAnimateText: onAnimateText,
      moreActions: moreActions,
      imageBuilder: imageBuilder,
      errorMessage: errorMessage,
      onSelect: (option) => Navigator.of(sheetContext).pop(option),
    ),
  );

  /// Invoked when the member selects a GIF or animated text item.
  final ValueChanged<AttachMediaOption> onSelect;

  /// Current GIF results rendered in the Search GIFs tab.
  final List<AttachMediaOption> gifResults;

  /// Current animated-text results rendered in the Animate Text tab.
  final List<AttachMediaOption> animatedTextResults;

  /// Called when the member edits or submits a GIF search query.
  final ValueChanged<String>? onSearchGifs;

  /// Called when the member edits or submits an animated-text phrase.
  final ValueChanged<String>? onAnimateText;

  /// Secondary options collapsed under the `More` toggle (paste URL, upload, curated).
  final List<AttachMediaMoreAction> moreActions;

  /// Optional custom image builder forwarded to [CalmGifPreview].
  final CalmGifImageBuilder? imageBuilder;

  /// Optional calm error/rate-limit banner message.
  final String? errorMessage;

  @override
  State<AttachMediaSheet> createState() => _AttachMediaSheetState();
}

class _AttachMediaSheetState extends State<AttachMediaSheet> with SingleTickerProviderStateMixin {
  late final TabController _tabs = .new(length: 2, vsync: this);
  final _searchController = TextEditingController();
  final _phraseController = TextEditingController();
  var _showMore = false;

  @override
  void dispose() {
    _tabs.dispose();
    _searchController.dispose();
    _phraseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;

    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final maxBottomPad = constraints.hasBoundedHeight
              ? math.max(0.0, constraints.maxHeight - 160)
              : keyboardInset;
          final effectiveBottomPad = math.min(keyboardInset, maxBottomPad);

          return Padding(
            padding: .only(left: 16, right: 16, top: 12, bottom: 12 + effectiveBottomPad),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: .min,
                crossAxisAlignment: .stretch,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text('Attach Media', style: theme.textTheme.titleMedium)),
                      if (widget.moreActions.isNotEmpty)
                        TextButton.icon(
                          key: const .new('attach_media_more_button'),
                          onPressed: () => setState(() => _showMore = !_showMore),
                          icon: Icon(_showMore ? Icons.expand_less : Icons.expand_more, size: 18),
                          label: const Text('More'),
                        ),
                    ],
                  ),
                  if (_showMore && widget.moreActions.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final action in widget.moreActions)
                          ActionChip(
                            avatar: Icon(action.icon, size: 16),
                            label: Text(action.label),
                            onPressed: action.onTap,
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 8),
                  TabBar(
                    controller: _tabs,
                    onTap: (_) => setState(() {}),
                    tabs: const [
                      Tab(text: 'Search GIFs'),
                      Tab(text: 'Animate Text'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (widget.errorMessage != null) ...[
                    Container(
                      padding: const .all(10),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerHighest,
                        borderRadius: .circular(10),
                      ),
                      child: Text(widget.errorMessage!, style: theme.textTheme.bodySmall),
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (_tabs.index == 0)
                    _TabPane(
                      fieldKey: const .new('attach_media_search_field'),
                      controller: _searchController,
                      hintText: 'Search calm, PG-safe GIFs...',
                      onChanged: widget.onSearchGifs,
                      options: widget.gifResults,
                      emptyMessage: 'Type a word above to search PG-safe GIFs.',
                      imageBuilder: widget.imageBuilder,
                      onSelect: widget.onSelect,
                    )
                  else
                    _TabPane(
                      fieldKey: const .new('attach_media_phrase_field'),
                      controller: _phraseController,
                      hintText: 'Type a short phrase to animate...',
                      onChanged: widget.onAnimateText,
                      options: widget.animatedTextResults,
                      emptyMessage: 'Type a phrase above to generate animated text.',
                      imageBuilder: widget.imageBuilder,
                      onSelect: widget.onSelect,
                    ),
                  const SizedBox(height: 12),
                  const _GiphyAttributionBar(),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _TabPane extends StatelessWidget {
  const _TabPane({
    required this.fieldKey,
    required this.controller,
    required this.hintText,
    required this.onChanged,
    required this.options,
    required this.emptyMessage,
    required this.imageBuilder,
    required this.onSelect,
  });

  final Key fieldKey;
  final TextEditingController controller;
  final String hintText;
  final ValueChanged<String>? onChanged;
  final List<AttachMediaOption> options;
  final String emptyMessage;
  final CalmGifImageBuilder? imageBuilder;
  final ValueChanged<AttachMediaOption> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .stretch,
      children: [
        TextField(
          key: fieldKey,
          controller: controller,
          decoration: InputDecoration(
            hintText: hintText,
            prefixIcon: const Icon(Icons.search),
            border: OutlineInputBorder(borderRadius: .circular(12)),
            isDense: true,
          ),
          onChanged: onChanged,
          onSubmitted: onChanged,
        ),
        const SizedBox(height: 12),
        if (options.isEmpty)
          Padding(
            padding: const .symmetric(vertical: 16),
            child: Text(
              emptyMessage,
              textAlign: .center,
              style: theme.textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
            ),
          )
        else
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final option in options)
                SizedBox(
                  width: 156,
                  child: Column(
                    mainAxisSize: .min,
                    crossAxisAlignment: .stretch,
                    children: [
                      CalmGifPreview(
                        stillUrl: option.stillUrl,
                        animatedUrl: option.animatedUrl,
                        title: option.title,
                        imageBuilder: imageBuilder,
                      ),
                      const SizedBox(height: 6),
                      FilledButton.tonal(
                        key: .new('attach_media_pick_${option.id}'),
                        onPressed: () => onSelect(option),
                        child: Text(
                          option.title.isEmpty ? 'Attach' : option.title,
                          maxLines: 1,
                          overflow: .ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class _GiphyAttributionBar extends StatelessWidget {
  const _GiphyAttributionBar();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Semantics(
      excludeSemantics: true,
      label: 'Powered by GIPHY',
      child: Row(
        key: const .new('giphy_attribution'),
        mainAxisAlignment: .center,
        children: [
          Icon(Icons.gif_box_outlined, size: 18, color: colors.onSurfaceVariant),
          const SizedBox(width: 6),
          Text(
            'Powered by GIPHY',
            style: theme.textTheme.labelMedium?.copyWith(
              color: colors.onSurfaceVariant,
              fontWeight: .w600,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }
}
