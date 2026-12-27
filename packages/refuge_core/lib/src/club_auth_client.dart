import 'dart:convert';
import 'package:http/http.dart' as http;

/// Exception thrown by authentication and membership operations.
final class ClubAuthException implements Exception {
  /// Creates a [ClubAuthException] with the provided [code].
  const ClubAuthException(this.code);

  /// The error code or message identifier.
  final String code;

  @override
  String toString() => 'ClubAuthException: $code';
}

/// Represents an active user session.
final class ClubSession {
  /// Creates a [ClubSession].
  const ClubSession({required this.idToken, required this.refreshToken, required this.email});

  /// The current identity token.
  final String idToken;

  /// The token used to obtain a new identity token.
  final String refreshToken;

  /// The user's email address.
  final String email;
}

/// Client for interacting with Firebase Authentication REST APIs.
final class FirebaseAuthRestClient {
  /// Creates a [FirebaseAuthRestClient] with the given [apiKey].
  FirebaseAuthRestClient({required this.apiKey, http.Client? httpClient})
    : _client = httpClient ?? http.Client();

  /// The Firebase API key.
  final String apiKey;

  /// The HTTP client used for requests.
  final http.Client _client;

  /// Signs up a new user with [email] and [password].
  Future<ClubSession> signUp(String email, String password) async {
    final body = {'email': email, 'password': password, 'returnSecureToken': true};
    final json = await _request(
      'POST',
      'https://identitytoolkit.googleapis.com/v1/accounts:signUp?key=$apiKey',
      body: body,
    );
    return ClubSession(
      idToken: json['idToken'] as String,
      refreshToken: json['refreshToken'] as String,
      email: json['email'] as String,
    );
  }

  /// Signs in an existing user with [email] and [password].
  Future<ClubSession> signIn(String email, String password) async {
    final body = {'email': email, 'password': password, 'returnSecureToken': true};
    final json = await _request(
      'POST',
      'https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=$apiKey',
      body: body,
    );
    return ClubSession(
      idToken: json['idToken'] as String,
      refreshToken: json['refreshToken'] as String,
      email: json['email'] as String,
    );
  }

  /// Refreshes the session using the provided [session].
  Future<ClubSession> refresh(ClubSession session) async {
    final body = {'grant_type': 'refresh_token', 'refresh_token': session.refreshToken};
    final json = await _request(
      'POST',
      'https://securetoken.googleapis.com/v1/token?key=$apiKey',
      body: body,
      isForm: true,
    );
    return ClubSession(
      idToken: json['id_token'] as String,
      refreshToken: json['refresh_token'] as String,
      email: session.email,
    );
  }

  /// Sends a verification email to the user.
  Future<void> sendVerificationEmail(String idToken) async {
    final body = {'requestType': 'VERIFY_EMAIL', 'idToken': idToken};
    await _request(
      'POST',
      'https://identitytoolkit.googleapis.com/v1/accounts:sendOobCode?key=$apiKey',
      body: body,
    );
  }

  /// Sends a password reset email to the provided [email].
  Future<void> sendPasswordReset(String email) async {
    final body = {'requestType': 'PASSWORD_RESET', 'email': email};
    await _request(
      'POST',
      'https://identitytoolkit.googleapis.com/v1/accounts:sendOobCode?key=$apiKey',
      body: body,
    );
  }

  /// Internal helper to perform HTTP requests and handle errors.
  Future<Map<String, dynamic>> _request(
    String method,
    String url, {
    Map<String, dynamic>? body,
    bool isForm = false,
  }) async {
    try {
      final request = http.Request(method, Uri.parse(url));
      if (isForm) {
        request.bodyFields = {
          for (final entry in (body ?? {}).entries) entry.key: '${entry.value}',
        };
      } else if (body != null) {
        request.body = jsonEncode(body);
        request.headers['Content-Type'] = 'application/json';
      }

      final response = await _client.send(request).timeout(const Duration(seconds: 10));
      final responseBody = await http.Response.fromStream(response);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return jsonDecode(responseBody.body) as Map<String, dynamic>;
      }

      final errorData = jsonDecode(responseBody.body) as Map<String, dynamic>;
      final errorMsg = (errorData['error'] as Map<String, dynamic>?)?['message'] as String?;
      if (errorMsg != null) {
        throw ClubAuthException(errorMsg.split(' ')[0]);
      }
      throw const ClubAuthException('unknown');
    } catch (e) {
      if (e is ClubAuthException) rethrow;
      throw const ClubAuthException('network');
    }
  }
}

/// Represents a view of a club member.
final class ClubMemberView {
  /// Creates a [ClubMemberView].
  const ClubMemberView({required this.uid, required this.displayName, required this.role});

  /// The unique identifier of the member.
  final String uid;

  /// The display name of the member.
  final String displayName;

  /// The role assigned to the member.
  final String role;
}

/// Represents an invitation to join a club.
final class ClubInviteView {
  /// Creates a [ClubInviteView].
  const ClubInviteView({
    required this.id,
    required this.maxUses,
    required this.usesCount,
    required this.revoked,
  });

  /// The unique identifier of the invite.
  final String id;

  /// The maximum number of times this invite can be used.
  final int maxUses;

  /// The number of times this invite has been used.
  final int usesCount;

  /// Whether the invite has been revoked.
  final bool revoked;
}

/// Public sandbox metadata for the invite-only club demo.
final class ClubSandboxNotice {
  /// Creates a [ClubSandboxNotice].
  const ClubSandboxNotice({required this.selfServeBootstrap, required this.resetNotice});

  /// Whether the first verified sign-in of an empty club becomes Organizer.
  final bool selfServeBootstrap;

  /// Optional human-readable reset schedule. Empty when sandbox mode is off.
  final String resetNotice;
}

/// Client for managing club memberships and invitations.
final class ClubMembershipClient {
  /// Creates a [ClubMembershipClient] with the given [baseUrl].
  ClubMembershipClient({this.baseUrl = '', http.Client? httpClient})
    : _client = httpClient ?? http.Client();

  /// The base URL for the membership API.
  final String baseUrl;

  /// The HTTP client used for requests.
  final http.Client _client;

  /// Reads public sandbox flags. This call does not send a sign-in token.
  Future<ClubSandboxNotice> sandbox() async {
    try {
      final request = http.Request('GET', Uri.parse('$baseUrl/api/v1/club-auth/sandbox'));
      final responseBody = await () async {
        final response = await _client.send(request);
        return http.Response.fromStream(response);
      }().timeout(const Duration(seconds: 10));
      if (responseBody.statusCode < 200 || responseBody.statusCode >= 300) {
        return const ClubSandboxNotice(selfServeBootstrap: false, resetNotice: '');
      }
      final json = jsonDecode(responseBody.body) as Map<String, dynamic>;
      final enabled = json['selfServeBootstrap'] == true;
      final notice = json['resetNotice'];
      return ClubSandboxNotice(
        selfServeBootstrap: enabled,
        resetNotice: enabled && notice is String ? notice : '',
      );
    } catch (_) {
      return const ClubSandboxNotice(selfServeBootstrap: false, resetNotice: '');
    }
  }

  /// Returns the current user's membership information.
  Future<ClubMemberView> me(String idToken) async {
    final json = await _request('GET', '$baseUrl/api/v1/club-auth/me', idToken);
    return ClubMemberView(
      uid: json['uid'] as String,
      displayName: json['displayName'] as String,
      role: json['role'] as String,
    );
  }

  /// Joins a club using the provided [code].
  Future<ClubMemberView> join(
    String idToken, {
    required String code,
    required String displayName,
    required bool acceptedRules,
  }) async {
    final body = {'code': code, 'displayName': displayName, 'acceptedRules': acceptedRules};
    final json = await _request('POST', '$baseUrl/api/v1/club-auth/join', idToken, body: body);
    return ClubMemberView(
      uid: json['uid'] as String,
      displayName: json['displayName'] as String,
      role: json['role'] as String,
    );
  }

  /// Retrieves the list of members in the club.
  Future<List<ClubMemberView>> members(String idToken) async {
    final json = await _request('GET', '$baseUrl/api/v1/club-auth/members', idToken);
    final items = json['items'] as List<dynamic>;
    return items.map((item) {
      final m = item as Map<String, dynamic>;
      return ClubMemberView(
        uid: m['uid'] as String,
        displayName: m['displayName'] as String,
        role: m['role'] as String,
      );
    }).toList();
  }

  /// Retrieves the list of active invites.
  Future<List<ClubInviteView>> invites(String idToken) async {
    final json = await _request('GET', '$baseUrl/api/v1/club-auth/invites', idToken);
    final items = json['items'] as List<dynamic>;
    return items.map((item) {
      final i = item as Map<String, dynamic>;
      return ClubInviteView(
        id: i['id'] as String,
        maxUses: i['maxUses'] as int,
        usesCount: i['usesCount'] as int,
        revoked: i['revoked'] as bool,
      );
    }).toList();
  }

  /// Creates a new invite and returns the generated [code].
  Future<String> createInvite(String idToken, {int maxUses = 1, int expiresInDays = 7}) async {
    final body = {'maxUses': maxUses, 'expiresInDays': expiresInDays};
    final json = await _request('POST', '$baseUrl/api/v1/club-auth/invites', idToken, body: body);
    return json['code'] as String;
  }

  /// Revokes an existing invite by its [id].
  Future<void> revokeInvite(String idToken, String id) async {
    await _request(
      'POST',
      '$baseUrl/api/v1/club-auth/invites/${Uri.encodeComponent(id)}/revoke',
      idToken,
    );
  }

  /// Sets the role for a specific user [uid].
  Future<void> setRole(String idToken, String uid, String role) async {
    final body = {'role': role};
    await _request(
      'PUT',
      '$baseUrl/api/v1/club-auth/members/${Uri.encodeComponent(uid)}/role',
      idToken,
      body: body,
    );
  }

  /// Removes a member from the club.
  Future<void> removeMember(String idToken, String uid) async {
    await _request(
      'DELETE',
      '$baseUrl/api/v1/club-auth/members/${Uri.encodeComponent(uid)}',
      idToken,
    );
  }

  /// Internal helper to perform HTTP requests and handle errors.
  Future<Map<String, dynamic>> _request(
    String method,
    String url,
    String idToken, {
    Map<String, dynamic>? body,
  }) async {
    try {
      final request = http.Request(method, Uri.parse(url));
      request.headers['Authorization'] = 'Bearer $idToken';
      if (body != null) {
        request.body = jsonEncode(body);
        request.headers['Content-Type'] = 'application/json';
      }

      final response = await _client.send(request).timeout(const Duration(seconds: 10));
      final responseBody = await http.Response.fromStream(response);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return jsonDecode(responseBody.body) as Map<String, dynamic>;
      }

      final errorData = jsonDecode(responseBody.body) as Map<String, dynamic>;
      final errorMsg = errorData['error'] as String?;
      if (errorMsg != null) {
        throw ClubAuthException(errorMsg);
      }
      throw const ClubAuthException('unknown');
    } catch (e) {
      if (e is ClubAuthException) rethrow;
      throw const ClubAuthException('network');
    }
  }
}
