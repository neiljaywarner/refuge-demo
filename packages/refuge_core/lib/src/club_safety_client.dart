import 'dart:convert';

import 'package:http/http.dart' as http;

import 'club_auth_client.dart';

/// Represents a post within a club.
class ClubPost {
  /// The unique identifier of the post.
  final String id;

  /// The UID of the author.
  final String authorUid;

  /// The display name of the author.
  final String authorName;

  /// The text content of the post.
  final String text;

  /// Whether the post is blurred.
  final bool blurred;

  /// Whether the post is hidden.
  final bool hidden;

  /// The ID of the post this is replying to, if any.
  final String? replyTo;

  /// The UID of the recipient, if any.
  final String? toUid;

  /// Creates a new [ClubPost].
  const ClubPost({
    required this.id,
    required this.authorUid,
    required this.authorName,
    required this.text,
    required this.blurred,
    required this.hidden,
    this.replyTo,
    this.toUid,
  });

  /// Creates a [ClubPost] from a JSON map.
  factory ClubPost.fromJson(Map<String, dynamic> json) => ClubPost(
    id: json['id'] as String,
    authorUid: json['authorUid'] as String,
    authorName: json['authorName'] as String,
    text: json['text'] as String,
    blurred: json['blurred'] as bool,
    hidden: json['hidden'] as bool,
    replyTo: json['replyTo'] as String?,
    toUid: json['toUid'] as String?,
  );
}

/// Represents a report submitted against content.
class ClubReport {
  /// The ID of the content being reported.
  final String contentId;

  /// The reason for the report.
  final String reason;

  /// The text description provided with the report.
  final String text;

  /// The UID of the author reporting.
  final String authorUid;

  /// The display name of the author reporting.
  final String authorName;

  /// Creates a new [ClubReport].
  const ClubReport({
    required this.contentId,
    required this.reason,
    required this.text,
    required this.authorUid,
    required this.authorName,
  });

  /// Creates a [ClubReport] from a JSON map.
  factory ClubReport.fromJson(Map<String, dynamic> json) => ClubReport(
    contentId: json['contentId'] as String,
    reason: json['reason'] as String,
    text: json['text'] as String,
    authorUid: json['authorUid'] as String,
    authorName: json['authorName'] as String,
  );
}

/// Represents a single line in the club audit log.
class ClubAuditLine {
  /// The UID of the actor who performed the action.
  final String actorUid;

  /// The action performed.
  final String action;

  /// The target of the action.
  final String target;

  /// The timestamp of the action.
  final String at;

  /// An optional reason for the action.
  final String? reason;

  /// Creates a new [ClubAuditLine].
  const ClubAuditLine({
    required this.actorUid,
    required this.action,
    required this.target,
    required this.at,
    this.reason,
  });

  /// Creates a [ClubAuditLine] from a JSON map.
  factory ClubAuditLine.fromJson(Map<String, dynamic> json) => ClubAuditLine(
    actorUid: json['actorUid'] as String,
    action: json['action'] as String,
    target: json['target'] as String,
    at: json['at'] as String,
    reason: json['reason'] as String?,
  );
}

/// Represents the configuration of a club space.
class ClubSpace {
  /// Whether the space is currently paused.
  final bool paused;

  /// Whether direct messages are enabled.
  final bool dmEnabled;

  /// Whether users must opt-in to DMs.
  final bool dmOptIn;

  /// Whether the space is muted.
  final bool muted;

  /// Creates a new [ClubSpace].
  const ClubSpace({
    required this.paused,
    required this.dmEnabled,
    required this.dmOptIn,
    required this.muted,
  });

  /// Creates a [ClubSpace] from a JSON map.
  factory ClubSpace.fromJson(Map<String, dynamic> json) => ClubSpace(
    paused: json['paused'] as bool,
    dmEnabled: json['dmEnabled'] as bool,
    dmOptIn: json['dmOptIn'] as bool,
    muted: json['muted'] as bool,
  );
}

/// Client for interacting with the Club Safety API.
final class ClubSafetyClient {
  /// The base URL for the API.
  final String baseUrl;

  /// The HTTP client used for requests.
  final http.Client _client;

  /// Creates a [ClubSafetyClient].
  ClubSafetyClient({this.baseUrl = '', http.Client? httpClient})
    : _client = httpClient ?? http.Client();

  /// Fetches the current space configuration.
  Future<ClubSpace> space(String idToken) => _send(
    'GET',
    'space',
    idToken,
  ).then((json) => ClubSpace.fromJson(json as Map<String, dynamic>));

  /// Fetches the club feed.
  Future<List<ClubPost>> feed(String idToken) =>
      _send('GET', 'feed', idToken).then((json) => _parsePosts(json));

  /// Fetches club messages.
  Future<List<ClubPost>> messages(String idToken) =>
      _send('GET', 'messages', idToken).then((json) => _parsePosts(json));

  /// Creates a new post.
  Future<void> createPost(String idToken, String text, {String? replyTo}) =>
      _send('POST', 'posts', idToken, {'text': text, 'replyTo': replyTo});

  /// Sends a direct message.
  Future<void> sendMessage(String idToken, {required String toUid, required String text}) =>
      _send('POST', 'messages', idToken, {'toUid': toUid, 'text': text});

  /// Reports content to moderators.
  Future<void> report(String idToken, String contentId, String reason) => _send(
    'POST',
    'content/${Uri.encodeComponent(contentId)}/report',
    idToken,
    {'reason': reason},
  );

  /// Performs a moderation action on content.
  Future<void> moderate(String idToken, String contentId, String action) =>
      _send('POST', 'content/${Uri.encodeComponent(contentId)}/$action', idToken);

  /// Fetches the list of reports.
  Future<List<ClubReport>> reports(String idToken) =>
      _send('GET', 'reports', idToken).then((json) => _parseReports(json));

  /// Mutes a member.
  Future<void> mute(String idToken, String uid, {int? hours}) => _send(
    'PUT',
    'members/${Uri.encodeComponent(uid)}/mute',
    idToken,
    hours != null ? {'hours': hours} : null,
  );

  /// Unmutes a member.
  Future<void> unmute(String idToken, String uid) =>
      _send('DELETE', 'members/${Uri.encodeComponent(uid)}/mute', idToken);

  /// Sets whether the space is paused.
  Future<void> setPaused(String idToken, bool paused) =>
      _send('PUT', 'space', idToken, {'paused': paused});

  /// Sets whether DMs are enabled.
  Future<void> setDmEnabled(String idToken, bool enabled) =>
      _send('PUT', 'settings', idToken, {'dmEnabled': enabled});

  /// Sets the DM opt-in status.
  Future<void> setDmOptIn(String idToken, bool allow) =>
      _send('PUT', 'me/dm', idToken, {'allow': allow});

  /// Fetches the audit log.
  Future<List<ClubAuditLine>> audit(String idToken) =>
      _send('GET', 'audit', idToken).then((json) => _parseAudit(json));

  /// Internal helper to parse post lists from JSON.
  List<ClubPost> _parsePosts(Map<String, dynamic> json) => (json['items'] as List<dynamic>)
      .map((e) => ClubPost.fromJson(e as Map<String, dynamic>))
      .toList();

  /// Internal helper to parse report lists from JSON.
  List<ClubReport> _parseReports(Map<String, dynamic> json) => (json['items'] as List<dynamic>)
      .map((e) => ClubReport.fromJson(e as Map<String, dynamic>))
      .toList();

  /// Internal helper to parse audit lines from JSON.
  List<ClubAuditLine> _parseAudit(Map<String, dynamic> json) => (json['items'] as List<dynamic>)
      .map((e) => ClubAuditLine.fromJson(e as Map<String, dynamic>))
      .toList();

  /// Sends an HTTP request and handles errors.
  Future<Map<String, Object?>> _send(
    String method,
    String path,
    String idToken, [
    Map<String, Object?>? body,
  ]) async {
    final uri = Uri.parse('$baseUrl/api/v1/club-auth/$path');
    final request = http.Request(method, uri);
    request.headers['Authorization'] = 'Bearer $idToken';
    request.headers['Content-Type'] = 'application/json';

    if (body != null) {
      request.body = jsonEncode(body);
    }

    try {
      // One deadline for headers and body, so a stalled reply cannot hang the screen.
      final response = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 10));

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return jsonDecode(response.body) as Map<String, Object?>;
      }

      final errorMap = jsonDecode(response.body) as Map<String, dynamic>;
      throw ClubAuthException(errorMap['error'] as String? ?? 'unknown');
    } on ClubAuthException {
      rethrow;
    } catch (e) {
      throw const ClubAuthException('network');
    }
  }
}
