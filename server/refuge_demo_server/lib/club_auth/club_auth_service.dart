import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

import 'club_store.dart';
import 'firebase_token_verifier.dart';

/// A JSON reply from [ClubAuthService].
final class ClubReply {
  /// Creates a reply with an HTTP [status] and JSON [body].
  const ClubReply(this.status, this.body);

  /// Creates an error reply carrying a stable error [code].
  ClubReply.error(this.status, String code) : body = {'error': code};

  /// HTTP status code.
  final int status;

  /// JSON object to send.
  final Map<String, Object?> body;
}

/// Returns the lowercase hex SHA-256 of an invite code, ignoring case and outer spaces.
String hashInviteCode(String code) =>
    sha256.convert(utf8.encode(code.trim().toUpperCase())).toString();

typedef _Action = Future<ClubReply> Function();

/// Server-side authentication and role checks for every club route.
final class ClubAuthService {
  /// Creates a service; [bootstrapOrganizerEmail] may claim the first organizer seat.
  ClubAuthService({
    required this.verifier,
    required this.store,
    this.bootstrapOrganizerEmail = '',
    DateTime Function()? clock,
    Random? random,
  }) : _clock = clock ?? DateTime.now,
       _random = random ?? Random.secure();

  /// Verifies bearer tokens.
  final TokenVerifier verifier;

  /// Members and invites.
  final ClubStore store;

  /// Verified email allowed to become the first organizer of an empty club.
  final String bootstrapOrganizerEmail;

  final DateTime Function() _clock;
  final Random _random;

  /// Handles one request; [path] is everything after `/api/v1/club-auth/`.
  Future<ClubReply> handle({
    required String method,
    required String path,
    String? authorization,
    String body = '',
  }) async {
    final header = authorization ?? '';
    final user = header.startsWith('Bearer ') ? await verifier.verify(header.substring(7)) : null;
    if (user == null) return .error(401, 'unauthenticated');
    if (!user.emailVerified) return .error(403, 'email_not_verified');

    final member = await store.member(user.uid) ?? await _bootstrap(user);
    final parts = path.split('/');
    if (parts case ['join']) {
      if (method != 'POST') return .error(405, 'method_not_allowed');
      return _join(user, member, body);
    }
    if (member == null) return .error(403, 'not_member');

    // Every route names its permission next to its handler, so no action can run unguarded.
    final Map<String, (ClubPermission, _Action)>? actions = switch (parts) {
      ['me'] => {'GET': (.viewContent, () async => ClubReply(200, _memberJson(member)))},
      ['feed'] || ['events'] => {
        'GET': (.viewContent, () async => const ClubReply(200, {'items': <Object?>[]})),
      },
      ['members'] => {'GET': (.viewContent, _members)},
      ['members', final uid] => {'DELETE': (.manageRoles, () => _remove(uid))},
      ['members', final uid, 'role'] => {'PUT': (.manageRoles, () => _setRole(uid, body))},
      ['invites'] => {
        'GET': (.manageInvites, _invites),
        'POST': (.manageInvites, () => _createInvite(member.uid, body)),
      },
      ['invites', final id, 'revoke'] => {'POST': (.manageInvites, () => _revoke(id))},
      _ => null,
    };
    if (actions == null) return .error(404, 'not_found');
    final action = actions[method];
    if (action == null) return .error(405, 'method_not_allowed');
    final (permission, run) = action;
    if (!roleAllows(member.role, permission)) return .error(403, 'forbidden');
    return run();
  }

  Future<ClubMember?> _bootstrap(VerifiedUser user) async {
    final allowed = bootstrapOrganizerEmail.trim().toLowerCase();
    if (allowed.isEmpty || allowed != user.email.toLowerCase()) return null;
    if ((await store.members()).isNotEmpty) return null;
    return store.addMember(ClubMember(uid: user.uid, displayName: 'Organizer', role: .organizer));
  }

  Future<ClubReply> _join(VerifiedUser user, ClubMember? existing, String body) async {
    final json = _object(body);
    if (json == null) return .error(400, 'invalid_json');
    if (json['acceptedRules'] != true) return .error(400, 'rules_not_accepted');
    final name = switch (json['displayName']) {
      final String value => value.trim(),
      _ => '',
    };
    if (name.isEmpty || name.length > 40 || name.contains('@')) return .error(400, 'invalid_name');
    if (existing != null) return ClubReply(200, _memberJson(existing));
    final code = json['code'];
    if (code is! String || code.trim().isEmpty) return .error(403, 'invalid_invite');
    final joined = await store.redeemInvite(
      hashInviteCode(code),
      ClubMember(uid: user.uid, displayName: name, role: .member),
      _clock(),
    );
    return joined == null ? .error(403, 'invalid_invite') : ClubReply(200, _memberJson(joined));
  }

  Future<ClubReply> _members() async => ClubReply(200, {
    'items': [for (final member in await store.members()) _memberJson(member)],
  });

  Future<ClubReply> _invites() async => ClubReply(200, {
    'items': [
      for (final invite in await store.invites())
        {
          'id': invite.id,
          'maxUses': invite.maxUses,
          'usesCount': invite.usesCount,
          'expiresAt': invite.expiresAt.toUtc().toIso8601String(),
          'revoked': invite.revokedAt != null,
        },
    ],
  });

  Future<ClubReply> _createInvite(String createdBy, String body) async {
    final json = _object(body);
    if (json == null) return .error(400, 'invalid_json');
    final maxUses = json['maxUses'] ?? 1;
    final days = json['expiresInDays'] ?? 7;
    if (maxUses is! int || days is! int || maxUses < 1 || maxUses > 100 || days < 1 || days > 30) {
      return .error(400, 'invalid_invite_options');
    }
    final code = _randomCode();
    final id = _randomCode();
    final expiresAt = _clock().add(Duration(days: days)).toUtc();
    await store.createInvite(
      ClubInvite(
        id: id,
        codeHash: hashInviteCode(code),
        createdBy: createdBy,
        maxUses: maxUses,
        usesCount: 0,
        expiresAt: expiresAt,
      ),
    );
    return ClubReply(201, {
      'id': id,
      'code': code,
      'maxUses': maxUses,
      'expiresAt': expiresAt.toIso8601String(),
    });
  }

  Future<ClubReply> _revoke(String id) async => await store.revokeInvite(id, _clock())
      ? const ClubReply(200, {'ok': true})
      : .error(404, 'not_found');

  Future<ClubReply> _setRole(String uid, String body) async {
    final json = _object(body);
    if (json == null) return .error(400, 'invalid_json');
    final role = ClubRole.values.where((role) => role.name == json['role']).firstOrNull;
    if (role == null) return .error(400, 'invalid_role');
    return _changed(await store.setRole(uid, role));
  }

  Future<ClubReply> _remove(String uid) async => _changed(await store.removeMember(uid));

  ClubReply _changed(MemberChange change) => switch (change) {
    .ok => const ClubReply(200, {'ok': true}),
    .notFound => .error(404, 'not_found'),
    .lastOrganizer => .error(409, 'last_organizer'),
  };

  // 16 characters from a 32-letter alphabet: 80 random bits, no look-alike letters.
  String _randomCode() {
    const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    return List.generate(16, (_) => alphabet[_random.nextInt(alphabet.length)]).join();
  }

  Map<String, Object?> _memberJson(ClubMember member) => {
    'uid': member.uid,
    'displayName': member.displayName,
    'role': member.role.name,
  };

  Map<String, Object?>? _object(String body) {
    try {
      final decoded = jsonDecode(body);
      return decoded is Map<String, Object?> ? decoded : null;
    } on FormatException {
      return null;
    }
  }
}
