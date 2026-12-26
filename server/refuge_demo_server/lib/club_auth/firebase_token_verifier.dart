import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';

/// Represents a successfully verified user from a Firebase ID token.
final class VerifiedUser {
  /// Creates a [VerifiedUser].
  const VerifiedUser({required this.uid, required this.email, required this.emailVerified});

  /// The unique identifier for the user.
  final String uid;

  /// The user's email address.
  final String email;

  /// Whether the user's email has been verified.
  final bool emailVerified;
}

/// Defines the interface for verifying authentication tokens.
abstract interface class TokenVerifier {
  /// Verifies a [token] and returns a [VerifiedUser] if valid, otherwise null.
  Future<VerifiedUser?> verify(String token);
}

/// A function type that fetches Google's current signing certificates.
typedef CertificateFetcher = Future<Map<String, String>> Function();

/// Verifies Firebase Auth ID tokens using Google's public certificates.
final class FirebaseTokenVerifier implements TokenVerifier {
  /// Creates a [FirebaseTokenVerifier].
  FirebaseTokenVerifier({
    required this.projectId,
    required this.fetchCertificates,
    this.cacheFor = const Duration(hours: 1),
    this.clock,
  });

  /// The Firebase project ID.
  final String projectId;

  /// A function to fetch the latest certificates.
  final CertificateFetcher fetchCertificates;

  /// How long to cache the certificates.
  final Duration cacheFor;

  /// An optional clock function for testing.
  final DateTime Function()? clock;

  Map<String, String>? _cachedCerts;
  DateTime? _lastFetch;

  /// Returns the current time using [clock] or [DateTime.now].
  DateTime _now() => clock?.call() ?? DateTime.now();

  /// Cached certificates, refetched when expired or when [kid] is new (key rotation). Refetches
  /// are at most one per minute so unknown key ids cannot flood Google.
  Future<Map<String, String>> _certificatesFor(String kid) async {
    final now = _now();
    final last = _lastFetch;
    final cached = _cachedCerts;
    if (cached != null && last != null) {
      final age = now.difference(last);
      final fresh = age <= cacheFor && cached.containsKey(kid);
      if (fresh || age <= const Duration(minutes: 1)) return cached;
    }
    final fetched = await fetchCertificates();
    _cachedCerts = fetched;
    _lastFetch = now;
    return fetched;
  }

  @override
  Future<VerifiedUser?> verify(String token) async {
    try {
      final jwt = JWT.decode(token);
      final kid = jwt.header?['kid'] as String?;
      if (kid == null) return null;

      if (jwt.header?['alg'] != 'RS256') return null;

      final certs = await _certificatesFor(kid);
      final pem = certs[kid];
      if (pem == null) return null;

      final decoded = JWT.verify(token, RSAPublicKey.cert(pem));
      final payload = decoded.payload;
      if (payload is! Map<String, dynamic>) return null;

      final nowEpoch = _now().millisecondsSinceEpoch ~/ 1000;

      final exp = payload['exp'] as int?;
      if (exp == null || exp <= nowEpoch) return null;

      final iat = payload['iat'] as int?;
      if (iat == null || iat > nowEpoch + 60) return null;

      if (payload['aud'] != projectId) return null;
      if (payload['iss'] != 'https://securetoken.google.com/$projectId') {
        return null;
      }

      final sub = payload['sub'] as String?;
      if (sub == null || sub.isEmpty || sub.length > 128) return null;

      final email = payload['email'] as String? ?? '';
      final emailVerified = payload['email_verified'] == true;

      return VerifiedUser(uid: sub, email: email, emailVerified: emailVerified);
    } catch (_) {
      return null;
    }
  }
}
