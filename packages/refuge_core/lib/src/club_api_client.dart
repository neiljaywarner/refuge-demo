import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// A guest signup on a live club slot returned by `/api/v1/clubs/{club}/slots`.
class ClubSignup {
  /// Creates a [ClubSignup].
  const ClubSignup({this.clientId, required this.displayName, required this.createdAt});

  /// Parses a [ClubSignup] from JSON returned by the club slots route.
  factory ClubSignup.fromJson(Map<String, dynamic> json) => ClubSignup(
    clientId: json['clientId'] as String?,
    displayName: _requireString(json, 'displayName'),
    createdAt: DateTime.parse(_requireString(json, 'createdAt')).toUtc(),
  );

  /// Echoed guest token when matching the `x-club-guest` request header.
  final String? clientId;

  /// Display name shown on the sheet or pace group.
  final String displayName;

  /// UTC timestamp when the signup row was created.
  final DateTime createdAt;

  /// Whether this signup belongs to the caller's guest token.
  bool get isCurrentGuest => clientId != null && clientId!.isNotEmpty;
}

/// A tee time or run pace group returned by `/api/v1/clubs/{club}/slots`.
class ClubSlot {
  /// Creates a [ClubSlot].
  const ClubSlot({
    required this.id,
    required this.club,
    required this.label,
    required this.startsAt,
    required this.capacity,
    required this.count,
    required this.signups,
  });

  /// Parses a [ClubSlot] and its signups from JSON.
  factory ClubSlot.fromJson(Map<String, dynamic> json) {
    final rawSignups = json['signups'];
    if (rawSignups is! List<dynamic>) {
      throw const FormatException('Expected list field "signups".');
    }
    final parsedSignups = [
      for (final item in rawSignups)
        if (item is Map)
          ClubSignup.fromJson(Map<String, dynamic>.from(item))
        else
          throw const FormatException('Expected object inside "signups".'),
    ];
    final rawCapacity = json['capacity'];
    final rawCount = json['count'];
    return ClubSlot(
      id: _requireString(json, 'id'),
      club: _requireString(json, 'club'),
      label: _requireString(json, 'label'),
      startsAt: DateTime.parse(_requireString(json, 'startsAt')).toUtc(),
      capacity: rawCapacity == null ? null : _requireInt(rawCapacity, 'capacity'),
      count: rawCount == null ? parsedSignups.length : _requireInt(rawCount, 'count'),
      signups: List.unmodifiable(parsedSignups),
    );
  }

  /// Stable slot identifier (for example `slot-a1`).
  final String id;

  /// Club slug (for example `club-a` or `club-b`).
  final String club;

  /// Human-readable sheet label.
  final String label;

  /// Scheduled start time in UTC.
  final DateTime startsAt;

  /// Optional per-slot capacity (`null` when unlimited).
  final int? capacity;

  /// Total number of stored signups on this slot.
  final int count;

  /// Signups currently assigned to this slot.
  final List<ClubSignup> signups;

  /// Whether a capped slot has reached [capacity].
  bool get isFull => capacity != null && count >= capacity!;

  /// Remaining open spots, or `null` when [capacity] is unlimited.
  int? get spotsRemaining =>
      capacity == null ? null : (capacity! - count).clamp(0, capacity!).toInt();

  /// Whether the active guest (`x-club-guest`) appears in [signups].
  bool get isSignedUp => signups.any((signup) => signup.isCurrentGuest);
}

/// Outcome of a club slot signup or cancellation request.
enum ClubWriteStatus {
  /// Write succeeded or cancellation left the guest removed.
  ok,

  /// Slot has already reached capacity (`409 full`).
  full,

  /// Display name failed server length or character checks (`400 invalid_name`).
  invalidName,

  /// Guest token failed server validation (`400 invalid_client`).
  invalidClient,

  /// Slot slug does not exist for this club (`404 missing_slot`).
  missingSlot,

  /// Transport error, timeout, or unexpected server response.
  networkError,
}

/// Typed result of a `POST` or `DELETE` club signup call.
class ClubWriteResult {
  /// Creates a [ClubWriteResult].
  const ClubWriteResult(this.status, {this.count, this.message});

  /// Status category returned by the API or transport layer.
  final ClubWriteStatus status;

  /// Updated slot signup count returned on a successful `POST`.
  final int? count;

  /// Optional user-facing message explaining non-ok outcomes.
  final String? message;

  /// Whether the operation succeeded.
  bool get isOk => status == .ok;
}

/// Exception thrown when loading live club slots fails instead of faking data.
class ClubApiException implements Exception {
  /// Creates a [ClubApiException].
  const ClubApiException(this.message, {this.statusCode});

  /// Description of the fetch failure.
  final String message;

  /// Optional HTTP status code if the server replied with an error.
  final int? statusCode;

  @override
  String toString() =>
      statusCode == null ? 'ClubApiException: $message' : 'ClubApiException($statusCode): $message';
}

/// Honest HTTP client for `/api/v1/clubs/**` backed by Postgres `club_slots`.
///
/// Unlike [RefugeDemoApiClient], [fetchSlots] never falls back to silent
/// fake fixtures when the server cannot be reached.
class ClubApiClient {
  /// Creates a [ClubApiClient] targeting [baseUrl].
  ClubApiClient({
    required this.baseUrl,
    http.Client? httpClient,
    this.timeout = const Duration(seconds: 6),
  }) : _httpClient = httpClient ?? http.Client();

  /// Base HTTP origin (e.g. `https://demo.refugesite.com` or empty for same-origin).
  final String baseUrl;

  /// Per-request network timeout.
  final Duration timeout;

  final http.Client _httpClient;

  static final RegExp _slugPattern = RegExp(r'^[a-z0-9-]+$');

  Uri _endpoint(String path) {
    final trimmed = baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl;
    return Uri.parse('$trimmed$path');
  }

  /// Loads live slots for [club], throwing [ClubApiException] on any error.
  Future<List<ClubSlot>> fetchSlots(String club, {String? guestId}) async {
    _requireSlug(club, 'club');
    final headers = <String, String>{
      if (guestId != null && guestId.isNotEmpty) 'x-club-guest': guestId,
    };
    try {
      final response = await _httpClient
          .get(_endpoint('/api/v1/clubs/$club/slots'), headers: headers)
          .timeout(timeout);
      if (response.statusCode != 200) {
        throw ClubApiException(
          'Server returned status ${response.statusCode}.',
          statusCode: response.statusCode,
        );
      }
      final payload = _tryDecodeObject(response.body);
      final rawSlots = payload?['slots'];
      if (rawSlots is! List<dynamic>) {
        throw const ClubApiException('Malformed club slots payload.');
      }
      return [
        for (final item in rawSlots)
          if (item is Map)
            ClubSlot.fromJson(Map<String, dynamic>.from(item))
          else
            throw const ClubApiException('Malformed club slot entry.'),
      ];
    } on ClubApiException {
      rethrow;
    } on TimeoutException {
      throw const ClubApiException('Request timed out while reaching the club server.');
    } on FormatException {
      throw const ClubApiException('Invalid JSON returned by club server.');
    } on TypeError {
      throw const ClubApiException('Unexpected field type in club server response.');
    } on Object {
      throw const ClubApiException('Could not reach the club server.');
    }
  }

  /// Signs [clientId] (`displayName`) up for [slotId] in [club].
  Future<ClubWriteResult> signUp({
    required String club,
    required String slotId,
    required String clientId,
    required String displayName,
  }) async {
    _requireSlug(club, 'club');
    _requireSlug(slotId, 'slotId');
    try {
      final response = await _httpClient
          .post(
            _endpoint('/api/v1/clubs/$club/slots/$slotId/signup'),
            headers: const {'content-type': 'application/json'},
            body: jsonEncode({'clientId': clientId, 'displayName': displayName}),
          )
          .timeout(timeout);
      return _mapWriteResponse(response);
    } on Object {
      return const ClubWriteResult(
        .networkError,
        message: 'Could not reach the server. Please retry.',
      );
    }
  }

  /// Removes [clientId] from [slotId] in [club].
  Future<ClubWriteResult> cancel({
    required String club,
    required String slotId,
    required String clientId,
  }) async {
    _requireSlug(club, 'club');
    _requireSlug(slotId, 'slotId');
    try {
      final response = await _httpClient
          .delete(
            _endpoint('/api/v1/clubs/$club/slots/$slotId/signup'),
            headers: const {'content-type': 'application/json'},
            body: jsonEncode({'clientId': clientId}),
          )
          .timeout(timeout);
      return _mapWriteResponse(response);
    } on Object {
      return const ClubWriteResult(
        .networkError,
        message: 'Could not reach the server. Please retry.',
      );
    }
  }

  /// Releases the underlying HTTP client.
  void dispose() => _httpClient.close();

  ClubWriteResult _mapWriteResponse(http.Response response) {
    final payload = _tryDecodeObject(response.body);
    final error = payload?['error'];
    final rawCount = payload?['count'];
    return switch (response.statusCode) {
      200 when payload?['ok'] == true => ClubWriteResult(
        .ok,
        count: rawCount is int ? rawCount : null,
      ),
      409 => const ClubWriteResult(.full, message: 'That slot just filled up.'),
      400 when error == 'invalid_name' => const ClubWriteResult(
        .invalidName,
        message: 'Enter a name between 1 and 24 characters.',
      ),
      400 when error == 'invalid_client' => const ClubWriteResult(
        .invalidClient,
        message: 'Invalid guest session.',
      ),
      404 => const ClubWriteResult(.missingSlot, message: 'That slot is no longer available.'),
      _ => const ClubWriteResult(
        .networkError,
        message: 'Could not reach the server. Please retry.',
      ),
    };
  }
}

void _requireSlug(String value, String name) {
  if (!_slugPatternCheck(value)) {
    throw ArgumentError.value(value, name, 'Expected lowercase slug matching [a-z0-9-]+.');
  }
}

bool _slugPatternCheck(String value) => ClubApiClient._slugPattern.hasMatch(value);

String _requireString(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is String && value.isNotEmpty) return value;
  throw FormatException('Missing or invalid string field "$key".');
}

int _requireInt(Object? value, String key) {
  if (value is int) return value;
  throw FormatException('Expected integer field "$key".');
}

Map<String, dynamic>? _tryDecodeObject(String raw) {
  if (raw.trim().isEmpty) return null;
  try {
    final decoded = jsonDecode(raw);
    if (decoded is Map) return Map<String, dynamic>.from(decoded);
  } on FormatException {
    return null;
  }
  return null;
}
