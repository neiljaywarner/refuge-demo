import 'package:refuge_core/refuge_core.dart';
import 'package:test/test.dart';

void main() {
  group('Shared safety moderation toolkit (#243)', () {
    late SafetyModeration safety;

    setUp(() => safety = .new(policy: .preteenSafe));

    test('member report of a post or message lands in the moderator queue', () {
      final postReport = safety.report(kind: .post, targetId: 'post-1', reporterId: 'member-a');
      final messageReport = safety.report(kind: .message, targetId: 'dm-1', reporterId: 'member-b');

      expect(safety.moderatorQueue, hasLength(2));
      expect(safety.moderatorQueue.first.id, postReport.id);
      expect(safety.moderatorQueue.last.targetId, messageReport.targetId);
      expect(safety.auditLog.map((entry) => entry.action), [
        SafetyAuditAction.report,
        SafetyAuditAction.report,
      ]);
    });

    test('moderator hide removes the report and hides the content', () {
      safety.report(kind: .post, targetId: 'post-1', reporterId: 'member-a');
      safety.hide(kind: .post, targetId: 'post-1', actorId: 'moderator-1');

      expect(safety.isHidden('post-1', kind: .post), isTrue);
      expect(safety.moderatorQueue, isEmpty);
      expect(safety.auditLog.last.action, SafetyAuditAction.hide);
    });

    test('moderator remove hides content and records the action', () {
      safety.report(kind: .message, targetId: 'dm-1', reporterId: 'member-a');
      safety.remove(kind: .message, targetId: 'dm-1', actorId: 'moderator-1');

      expect(safety.isHidden('dm-1', kind: .message), isTrue);
      expect(safety.moderatorQueue, isEmpty);
      expect(safety.auditLog.last.action, SafetyAuditAction.remove);
    });

    test('moderator mute blocks posting for that member', () {
      expect(safety.canPost('member-a'), isTrue);
      safety.mute(memberId: 'member-a', actorId: 'moderator-1');

      expect(safety.isMuted('member-a'), isTrue);
      expect(safety.canPost('member-a'), isFalse);
      expect(safety.canPost('member-b'), isTrue);
      expect(safety.auditLog.last.action, SafetyAuditAction.mute);
    });

    test('organizer or moderator pause blocks new posts until resume', () {
      safety.pauseSpace(actorId: 'organizer-1');
      expect(safety.spacePaused, isTrue);
      expect(safety.canPost('member-a'), isFalse);
      expect(safety.auditLog.last.action, SafetyAuditAction.pause);

      safety.resumeSpace(actorId: 'moderator-1');
      expect(safety.spacePaused, isFalse);
      expect(safety.canPost('member-a'), isTrue);
      expect(safety.auditLog.last.action, SafetyAuditAction.resume);
    });

    test('direct messages require mutual opt-in under preteen-safe defaults', () {
      expect(safety.canSendDirectMessage(fromId: 'member-a', toId: 'member-b'), isFalse);

      safety.setDirectMessageOptIn(memberId: 'member-a', allowed: true);
      expect(safety.canSendDirectMessage(fromId: 'member-a', toId: 'member-b'), isFalse);

      safety.setDirectMessageOptIn(memberId: 'member-b', allowed: true);
      expect(safety.canSendDirectMessage(fromId: 'member-a', toId: 'member-b'), isTrue);
      expect(safety.canSendDirectMessage(fromId: 'member-a', toId: 'member-a'), isFalse);
    });

    test('open defaults allow a direct message without opt-in', () {
      final open = SafetyModeration(policy: .open);
      expect(open.canSendDirectMessage(fromId: 'member-a', toId: 'member-b'), isTrue);
    });

    test('muted members cannot send a direct message even after mutual opt-in', () {
      safety
        ..setDirectMessageOptIn(memberId: 'member-a', allowed: true)
        ..setDirectMessageOptIn(memberId: 'member-b', allowed: true)
        ..mute(memberId: 'member-a', actorId: 'moderator-1');

      expect(safety.canSendDirectMessage(fromId: 'member-a', toId: 'member-b'), isFalse);
    });

    test('supplied timestamps are stored in UTC across moderation actions', () {
      final local = DateTime(2026, 12, 26, 6, 15);
      expect(local.isUtc, isFalse);

      final report = safety.report(
        kind: .post,
        targetId: 'post-1',
        reporterId: 'member-a',
        at: local,
      );
      safety.hide(kind: .post, targetId: 'post-1', actorId: 'moderator-1', at: local);
      safety.remove(kind: .message, targetId: 'dm-1', actorId: 'moderator-1', at: local);
      safety.mute(memberId: 'member-a', actorId: 'moderator-1', at: local);
      safety.unmute(memberId: 'member-a', actorId: 'moderator-1', at: local);
      safety.pauseSpace(actorId: 'organizer-1', at: local);
      safety.resumeSpace(actorId: 'organizer-1', at: local);

      expect(report.createdAt.isUtc, isTrue);
      expect(report.createdAt, local.toUtc());
      expect(safety.auditLog.every((entry) => entry.at.isUtc), isTrue);
      expect(safety.auditLog.map((entry) => entry.at), everyElement(local.toUtc()));
    });

    test('post and message IDs do not collide when hiding or reporting', () {
      safety
        ..report(kind: .post, targetId: 'shared-1', reporterId: 'member-a')
        ..report(kind: .message, targetId: 'shared-1', reporterId: 'member-b')
        ..hide(kind: .post, targetId: 'shared-1', actorId: 'moderator-1');

      expect(safety.isHidden('shared-1', kind: .post), isTrue);
      expect(safety.isHidden('shared-1', kind: .message), isFalse);
      expect(safety.moderatorQueue, hasLength(1));
      expect(safety.moderatorQueue.single.kind, SafetyTargetKind.message);
    });

    test('a second report of the same kind and ID does not add another audit row', () {
      final first = safety.report(kind: .post, targetId: 'post-1', reporterId: 'member-a');
      final second = safety.report(kind: .post, targetId: 'post-1', reporterId: 'member-b');

      expect(second.id, first.id);
      expect(safety.moderatorQueue, hasLength(1));
      expect(safety.auditLog.where((entry) => entry.action == .report), hasLength(1));
    });

    test('dismiss clears the matching queue report without hiding the target', () {
      safety.report(kind: .post, targetId: 'post-1', reporterId: 'member-a');
      safety.dismiss(kind: .post, targetId: 'post-1');

      expect(safety.moderatorQueue, isEmpty);
      expect(safety.isHidden('post-1', kind: .post), isFalse);
    });
  });
}
