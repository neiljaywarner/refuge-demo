// Keep the Flutter SDK import for compatibility with older Flutter releases.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:refuge_core/refuge_core.dart';

/// In-memory report queue for the shared Refuge preteen-safety demo preview.
///
/// This is not production moderation, sign-in, or a live organizer inbox.
class RefugePreteenSafetyPreview {
  final List<DemoPost> _reported = <DemoPost>[];

  /// Reported posts waiting in the demo Organizer Queue.
  List<DemoPost> get reportedPosts => .unmodifiable(_reported);

  /// Whether [id] is already in the demo report queue.
  bool isReported(String id) => _reported.any((post) => post.id == id);

  /// Submits [post] to the demo Organizer Queue once.
  void report(DemoPost post) {
    if (isReported(post.id)) return;
    _reported.add(post);
  }

  /// Removes [id] from the demo queue without hiding the post.
  void dismiss(String id) => _reported.removeWhere((post) => post.id == id);

  /// Clears the demo queue for a preset change.
  void reset() => _reported.clear();
}

/// Keys for the shared Refuge preteen-safety demo preview.
abstract final class RefugeSafetyPreviewKeys {
  /// DM Guardrails demo-preview badge.
  static const dmGuardrails = ValueKey<String>('refuge-dm-guardrails-preview');

  /// Report Post action for [id] in Member view.
  static ValueKey<String> reportPost(String id) => .new('refuge-report-post-$id');

  /// Organizer Queue card in Organizer view.
  static const organizerQueue = ValueKey<String>('refuge-organizer-report-queue');

  /// Dismiss action for reported post [id].
  static ValueKey<String> dismissReport(String id) => .new('refuge-dismiss-report-$id');

  /// Hide action for reported post [id].
  static ValueKey<String> hideReported(String id) => .new('refuge-hide-reported-$id');
}

/// Visible DM Guardrails badge labeled as a shared Refuge demo preview.
class DmGuardrailsBadge extends StatelessWidget {
  /// Creates the organizer-approved DM Guardrails demo-preview badge.
  const DmGuardrailsBadge({super.key});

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
        'DM Guardrails: Organizer-Approved Only · Demo preview',
        style: theme.textTheme.labelSmall,
      ),
    );
  }
}

/// Member-view Report Post action for the shared Refuge demo preview.
class ReportPostButton extends StatelessWidget {
  /// Creates a Report Post button for [postId].
  const ReportPostButton({super.key, required this.postId, required this.onReport});

  /// Post identifier submitted to the demo queue.
  final String postId;

  /// Submits the post to the Organizer Queue.
  final VoidCallback onReport;

  @override
  Widget build(BuildContext context) => Align(
    alignment: .centerRight,
    child: TextButton(
      key: RefugeSafetyPreviewKeys.reportPost(postId),
      style: TextButton.styleFrom(visualDensity: .compact, tapTargetSize: .shrinkWrap),
      onPressed: onReport,
      child: const Text('Report Post'),
    ),
  );
}

/// Organizer Queue for reported posts in the shared Refuge demo preview.
class OrganizerReportQueue extends StatelessWidget {
  /// Creates the Organizer Queue for [preview].
  const OrganizerReportQueue({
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
            Text('Organizer Queue · Demo preview', style: theme.textTheme.titleSmall),
            const SizedBox(height: 6),
            if (reports.isEmpty)
              Text('No reported posts in this demo preview.', style: theme.textTheme.bodySmall)
            else
              for (final post in reports) ...[
                Text(post.title, style: theme.textTheme.bodyMedium),
                Wrap(
                  spacing: 8,
                  children: [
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
