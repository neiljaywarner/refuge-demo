import 'package:refuge_core/refuge_core.dart';
import 'refuge_preteen_safety_preview.dart';

/// The unique identifier for the demo teaser post.
const demoTeaserPostId = 'demo-teaser-spoiler';

/// Creates a benign fictional post for demonstration purposes.
DemoPost demoTeaserPost({required String spaceName, required DateTime now}) => DemoPost(
  id: demoTeaserPostId,
  authorId: 'demo-sample-member',
  authorName: 'Sample Member',
  authorHandle: 'sample_member',
  spaceName: spaceName,
  title: 'Unmarked comeback teaser spoiler',
  body:
      'I think the teaser shows the new concept colors. Did anyone '
      'else catch it?',
  createdAt: now.subtract(const Duration(minutes: 20)),
);

/// Returns a copy of the post with a kpop_spoiler metadata flag set to true.
DemoPost blurredSpoilerCopy(DemoPost post) => DemoPost(
  id: post.id,
  authorId: post.authorId,
  authorName: post.authorName,
  authorHandle: post.authorHandle,
  spaceName: post.spaceName,
  spaceId: post.spaceId,
  title: post.title,
  body: post.body,
  createdAt: post.createdAt,
  kind: post.kind,
  metadata: PostMetadata.tryParse({...?post.metadata?.toJson(), 'kpop_spoiler': true}),
);

/// Seeds the demo environment with a teaser post and moderation actions.
void seedDemoModeration({
  required RefugePreteenSafetyPreview queue,
  required SafetyModeration tools,
  required DemoPost teaser,
  required DateTime now,
}) {
  queue.report(teaser);
  tools.report(
    kind: SafetyTargetKind.post,
    targetId: teaser.id,
    reporterId: 'sample-member',
    at: now.subtract(const Duration(minutes: 15)),
  );
  tools.pauseSpace(actorId: 'organizer', at: now.subtract(const Duration(hours: 2)));
  tools.resumeSpace(actorId: 'organizer', at: now.subtract(const Duration(minutes: 110)));
}
