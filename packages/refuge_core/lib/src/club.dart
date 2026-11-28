import 'dart:convert';

import 'package:http/http.dart' as http;

/// One person on a club slot.
class ClubSignup {
  /// Creates a signup.
  const ClubSignup({
    required this.clientId,
    required this.displayName,
    required this.createdAt,
  });

  /// Parses a signup object from the club slots API.
  factory ClubSignup.fromJson(Map<String, dynamic> json) {
    return ClubSignup(
      clientId: (json['clientId'] ?? '').toString(),
      displayName: (json['displayName'] ?? '').toString(),
      createdAt:
          DateTime.tryParse((json['createdAt'] ?? '').toString())?.toUtc() ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    );
  }

  /// Browser-local guest id. Not an account.
  final String clientId;

  /// Made-up name shown on the sheet.
  final String displayName;

  /// When the signup was stored, in UTC.
  final DateTime createdAt;
}

/// A reservable slot on a club sheet, with the people currently in it.
class ClubSlot {
  /// Creates a slot.
  const ClubSlot({
    required this.id,
    required this.club,
    required this.label,
    required this.startsAt,
    required this.capacity,
    required this.signups,
  });

  /// Parses a slot object from `GET /api/v1/clubs/{club}/slots`.
  factory ClubSlot.fromJson(Map<String, dynamic> json) {
    final rawSignups = json['signups'] as List<dynamic>? ?? const [];
    return ClubSlot(
      id: (json['id'] ?? '').toString(),
      club: (json['club'] ?? '').toString(),
      label: (json['label'] ?? '').toString(),
      startsAt:
          DateTime.tryParse((json['startsAt'] ?? '').toString())?.toUtc() ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      capacity: json['capacity'] == null ? null : _asInt(json['capacity']),
      signups: _signupsFrom(rawSignups),
    );
  }

  /// Stable slot id, unique across clubs.
  final String id;

  /// Club slug, such as `cedar-hollow`.
  final String club;

  /// Short label shown on the sheet, such as `7:50 AM`.
  final String label;

  /// Start time in UTC.
  final DateTime startsAt;

  /// Maximum signups, or null when the slot is unlimited.
  final int? capacity;

  /// Current signups, oldest first.
  final List<ClubSignup> signups;

  /// How many signups are stored on this slot.
  int get count => signups.length;

  /// True when a capacity is set and the slot has no room left.
  bool get isFull => capacity != null && count >= capacity!;
}

/// Result of asking the server to take a slot.
class ClubSignupResult {
  /// The signup was stored.
  const ClubSignupResult.ok() : isFull = false;

  /// The server rejected the signup because the slot is at capacity.
  const ClubSignupResult.full() : isFull = true;

  /// True when the server returned 409 `{error: "full"}`.
  final bool isFull;
}

/// The club API returned a status this client does not treat as a full slot.
class ClubApiException implements Exception {
  /// Creates an exception for [statusCode] and response [body].
  const ClubApiException(this.statusCode, this.body);

  /// HTTP status from the club API.
  final int statusCode;

  /// Response body, kept for tests and logs.
  final String body;

  @override
  String toString() => 'ClubApiException($statusCode, $body)';
}

/// HTTP client for `GET/POST/DELETE /api/v1/clubs/...`.
class ClubApiClient {
  /// Creates a client for [baseUrl]. [httpClient] is closed by [dispose]
  /// only when this client created it.
  ClubApiClient({required this.baseUrl, http.Client? httpClient})
    : _httpClient = httpClient ?? http.Client(),
      _ownsClient = httpClient == null;

  /// Origin of the demo server, without a path.
  final String baseUrl;

  final http.Client _httpClient;
  final bool _ownsClient;

  /// Loads the sheet for [club].
  Future<List<ClubSlot>> fetchSlots(String club) async {
    final response = await _httpClient.get(
      _endpoint('/api/v1/clubs/$club/slots'),
    );
    if (response.statusCode != 200) {
      throw ClubApiException(response.statusCode, response.body);
    }
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<Object?, Object?>) {
      throw ClubApiException(response.statusCode, response.body);
    }
    final rawSlots = decoded['slots'];
    if (rawSlots is! List) return const [];
    return [
      for (final item in rawSlots)
        if (item is Map<Object?, Object?>)
          ClubSlot.fromJson(Map<String, dynamic>.from(item)),
    ];
  }

  /// Stores a signup. A 409 response is [ClubSignupResult.full], not an exception.
  Future<ClubSignupResult> signUp({
    required String club,
    required String slotId,
    required String clientId,
    required String displayName,
  }) async {
    final response = await _httpClient.post(
      _endpoint('/api/v1/clubs/$club/slots/$slotId/signup'),
      headers: const {'content-type': 'application/json'},
      body: jsonEncode({'clientId': clientId, 'displayName': displayName}),
    );
    if (response.statusCode == 200) return const ClubSignupResult.ok();
    if (response.statusCode == 409) return const ClubSignupResult.full();
    throw ClubApiException(response.statusCode, response.body);
  }

  /// Removes [clientId] from [slotId]. Missing signups are still success.
  Future<void> cancel({
    required String club,
    required String slotId,
    required String clientId,
  }) async {
    final response = await _httpClient.delete(
      _endpoint('/api/v1/clubs/$club/slots/$slotId/signup'),
      headers: const {'content-type': 'application/json'},
      body: jsonEncode({'clientId': clientId}),
    );
    if (response.statusCode != 200) {
      throw ClubApiException(response.statusCode, response.body);
    }
  }

  /// Closes the HTTP client this instance created.
  void dispose() {
    if (_ownsClient) _httpClient.close();
  }

  Uri _endpoint(String path) {
    final trimmed = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    return Uri.parse('$trimmed$path');
  }
}

List<ClubSignup> _signupsFrom(List<dynamic> rawSignups) {
  return [
    for (final item in rawSignups)
      if (item is Map<Object?, Object?>)
        ClubSignup.fromJson(Map<String, dynamic>.from(item)),
  ];
}

int _asInt(Object? value) {
  if (value is int) return value;
  return int.parse(value.toString());
}
