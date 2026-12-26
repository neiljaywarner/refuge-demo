part of 'club_auth_service.dart';

/// Posting, reporting and moderation rules. Every rule is checked here, on the server.
extension _Safety on ClubAuthService {
  Future<bool> _blockedByPause(ClubMember member) async =>
      member.role == .member && await safety.paused();

  AuditRecord _audit(String actor, String action, String target, {String? reason}) => AuditRecord(
    actorUid: actor,
    action: action,
    target: target,
    at: _clock().toUtc(),
    reason: reason,
  );

  Future<Map<String, String>> _names() async => {
    for (final member in await store.members()) member.uid: member.displayName,
  };

  Future<ClubReply> _contentList(List<ClubContent> all) async {
    final names = await _names();
    return ClubReply(200, {
      'items': [
        for (final item in all)
          if (!item.hidden)
            {
              'id': item.id,
              'authorUid': item.authorUid,
              'authorName': names[item.authorUid] ?? 'Former member',
              'text': item.text,
              'blurred': item.blurred,
              'hidden': item.hidden,
              'replyTo': item.replyTo,
              'toUid': item.toUid,
            },
      ],
    });
  }

  Future<ClubReply> _space(ClubMember member) async => ClubReply(200, {
    'paused': await safety.paused(),
    'dmEnabled': await safety.dmEnabled(),
    'dmOptIn': await safety.dmOptIn(member.uid),
    'muted': await safety.isMuted(member.uid, _clock()),
  });

  // Shared by posts, comments and direct messages: who may write at all, and what.
  Future<(String, ClubReply?)> _writable(ClubMember member, Object? raw) async {
    if (await safety.isMuted(member.uid, _clock())) return ('', ClubReply.error(403, 'muted'));
    if (await _blockedByPause(member)) return ('', ClubReply.error(403, 'space_paused'));
    final text = raw is String ? raw.trim() : '';
    if (text.isEmpty || text.length > 1000) return ('', ClubReply.error(400, 'invalid_text'));
    return (text, null);
  }

  Future<ClubReply> _createPost(ClubMember member, String body) async {
    final json = _object(body);
    if (json == null) return .error(400, 'invalid_json');
    final (text, refused) = await _writable(member, json['text']);
    if (refused != null) return refused;
    final replyTo = json['replyTo'];
    if (replyTo != null) {
      final parent = replyTo is String ? await safety.content(replyTo) : null;
      if (parent == null || parent.hidden || parent.toUid != null) {
        return .error(404, 'not_found');
      }
    }
    return _save(
      ClubContent(
        id: _randomCode(),
        authorUid: member.uid,
        text: text,
        createdAt: _clock().toUtc(),
        replyTo: replyTo as String?,
      ),
    );
  }

  Future<ClubReply> _sendMessage(ClubMember member, String body) async {
    final json = _object(body);
    if (json == null) return .error(400, 'invalid_json');
    if (!await safety.dmEnabled()) return .error(403, 'dm_disabled');
    final (text, refused) = await _writable(member, json['text']);
    if (refused != null) return refused;
    final toUid = json['toUid'];
    if (toUid is! String ||
        toUid == member.uid ||
        await store.member(toUid) == null ||
        !await safety.dmOptIn(member.uid) ||
        !await safety.dmOptIn(toUid)) {
      return .error(403, 'dm_not_allowed');
    }
    return _save(
      ClubContent(
        id: _randomCode(),
        authorUid: member.uid,
        text: text,
        createdAt: _clock().toUtc(),
        toUid: toUid,
      ),
    );
  }

  Future<ClubReply> _save(ClubContent content) async {
    await safety.addContent(content);
    return ClubReply(201, {'id': content.id});
  }

  Future<ClubReply> _report(ClubMember member, String id, String body) async {
    final reason = _object(body)?['reason'];
    if (reason is! String || !const {'spoiler', 'unkind', 'safety'}.contains(reason)) {
      return .error(400, 'invalid_reason');
    }
    final content = await safety.content(id);
    // A direct message can be reported only by the two people in it.
    final visible =
        content != null &&
        !content.hidden &&
        (content.toUid == null || content.toUid == member.uid || content.authorUid == member.uid);
    if (!visible) return .error(404, 'not_found');
    await safety.addReport(
      ContentReport(
        contentId: id,
        reporterUid: member.uid,
        reason: reason,
        createdAt: _clock().toUtc(),
      ),
      _audit(member.uid, 'report', id, reason: reason),
    );
    return const ClubReply(200, {'ok': true});
  }

  Future<ClubReply> _reportQueue() async {
    final names = await _names();
    final items = <Map<String, Object?>>[];
    for (final report in await safety.reports()) {
      final content = await safety.content(report.contentId);
      if (content == null) continue;
      items.add({
        'contentId': report.contentId,
        'reason': report.reason,
        'text': content.text,
        'authorUid': content.authorUid,
        'authorName': names[content.authorUid] ?? 'Former member',
      });
    }
    return ClubReply(200, {'items': items});
  }

  Future<ClubReply> _moderate(ClubMember actor, String id, String action) async {
    final content = await safety.content(id);
    // Moderators never act on a direct message nobody reported.
    if (content == null ||
        content.toUid != null && !(await safety.reports()).any((r) => r.contentId == id)) {
      return .error(404, 'not_found');
    }
    final audit = _audit(actor.uid, action, id);
    switch (action) {
      case 'hide' || 'remove':
        await safety.hide(id, audit);
      case 'blur':
        await safety.blur(id, audit);
      default:
        await safety.dismiss(id, audit);
    }
    return const ClubReply(200, {'ok': true});
  }

  // Organizers cannot be muted; moderators can mute only ordinary members.
  Future<ClubReply?> _muteRefusal(ClubMember actor, String uid) async {
    final target = await store.member(uid);
    if (target == null) return .error(404, 'not_found');
    final outranks =
        target.role != .organizer && (actor.role == .organizer || target.role == .member);
    return outranks ? null : .error(403, 'forbidden');
  }

  Future<ClubReply> _mute(ClubMember actor, String uid, String body) async {
    final json = body.trim().isEmpty ? const <String, Object?>{} : _object(body);
    if (json == null) return .error(400, 'invalid_json');
    final hours = json['hours'];
    if (hours != null && (hours is! int || (hours != 1 && hours != 24))) {
      return .error(400, 'invalid_duration');
    }
    final refused = await _muteRefusal(actor, uid);
    if (refused != null) return refused;
    final until = hours is int ? _clock().toUtc().add(Duration(hours: hours)) : null;
    await safety.mute(
      uid,
      until,
      _audit(actor.uid, 'mute', uid, reason: hours == null ? 'until lifted' : '${hours}h'),
    );
    return const ClubReply(200, {'ok': true});
  }

  Future<ClubReply> _unmute(ClubMember actor, String uid) async {
    // An organizer may also lift a mute left over from before a promotion.
    final refused = actor.role == .organizer && await store.member(uid) != null
        ? null
        : await _muteRefusal(actor, uid);
    if (refused != null) return refused;
    await safety.unmute(uid, _audit(actor.uid, 'unmute', uid));
    return const ClubReply(200, {'ok': true});
  }

  Future<ClubReply> _flag(String body, String key, Future<void> Function(bool value) apply) async {
    final value = _object(body)?[key];
    if (value is! bool) return .error(400, 'invalid_json');
    await apply(value);
    return const ClubReply(200, {'ok': true});
  }

  Future<ClubReply> _auditTrail() async => ClubReply(200, {
    'items': [
      for (final line in await safety.auditLog())
        {
          'actorUid': line.actorUid,
          'action': line.action,
          'target': line.target,
          'at': line.at.toUtc().toIso8601String(),
          'reason': line.reason,
        },
    ],
  });
}
