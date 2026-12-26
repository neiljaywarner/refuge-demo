import 'package:flutter_test/flutter_test.dart';
import 'package:demo/src/demo_preview_seed.dart';
import 'package:demo/src/refuge_preteen_safety_preview.dart';
import 'package:refuge_core/refuge_core.dart';

void main() {
  test('seedDemoModeration and blurredSpoilerCopy work correctly', () {
    final queue = RefugePreteenSafetyPreview();
    final tools = SafetyModeration();
    final now = DateTime(2024, 1, 1);
    final teaser = demoTeaserPost(spaceName: 'kpop_hub', now: now);

    seedDemoModeration(queue: queue, tools: tools, teaser: teaser, now: now);

    expect(queue.reportedPosts.any((r) => r.id == teaser.id), isTrue);
    expect(tools.auditLog.length, 3);
    expect(tools.spacePaused, isFalse);

    final blurred = blurredSpoilerCopy(teaser);
    expect(blurred.id, teaser.id);
    expect(blurred.title, teaser.title);
    expect(blurred.metadata?.extra['kpop_spoiler'], isTrue);
  });
}
