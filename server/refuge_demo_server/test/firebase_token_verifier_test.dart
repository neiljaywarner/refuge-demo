import 'dart:io';

import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';
import 'package:refuge_demo_server/club_auth/firebase_token_verifier.dart';
import 'package:test/test.dart';

/// Tests for the [FirebaseTokenVerifier].
void main() {
  late String privatePem;
  late String certPem;
  late String otherKeyPem;

  // Throwaway keys are generated per run, so no private key is ever committed.
  setUpAll(() {
    final dir = Directory.systemTemp.createTempSync('token_verifier_test');
    void openssl(String args) {
      final result = Process.runSync('openssl', args.split(' '), workingDirectory: dir.path);
      if (result.exitCode != 0) throw StateError('openssl failed: ${result.stderr}');
    }

    openssl(
      'req -x509 -newkey rsa:2048 -nodes -keyout key.pem -out cert.pem -days 2 -subj /CN=unit-test',
    );
    openssl('genrsa -out other.pem 2048');
    String read(String name) => File('${dir.path}/$name').readAsStringSync();
    privatePem = read('key.pem');
    certPem = read('cert.pem');
    otherKeyPem = read('other.pem');
    dir.deleteSync(recursive: true);
  });

  /// Helper to sign a JWT with the provided parameters.
  String sign({Map<String, Object?>? claims, String kid = 'k1', required String keyPem}) {
    final now = DateTime.now();
    final defaultClaims = {
      'aud': 'demo-project',
      'iss': 'https://securetoken.google.com/demo-project',
      'sub': 'u1',
      'email': 'a@example.com',
      'email_verified': true,
      'iat': now.millisecondsSinceEpoch ~/ 1000 - 10,
      'exp': now.millisecondsSinceEpoch ~/ 1000 + 600,
    };

    final jwt = JWT({...defaultClaims, ...?claims}, header: {'kid': kid});

    return jwt.sign(RSAPrivateKey(keyPem), algorithm: JWTAlgorithm.RS256, noIssueAt: true);
  }

  group('FirebaseTokenVerifier', () {
    const projectId = 'demo-project';

    test('valid token returns correct user data', () async {
      final token = sign(keyPem: privatePem);
      final verifier = FirebaseTokenVerifier(
        projectId: projectId,
        fetchCertificates: () async => {'k1': certPem},
      );

      final user = await verifier.verify(token);

      expect(user, isNotNull);
      expect(user!.uid, 'u1');
      expect(user.email, 'a@example.com');
      expect(user.emailVerified, isTrue);
    });

    test('invalid tokens return null', () async {
      final verifier = FirebaseTokenVerifier(
        projectId: projectId,
        fetchCertificates: () async => {'k1': certPem},
      );

      final now = DateTime.now();
      final nowSec = now.millisecondsSinceEpoch ~/ 1000;

      final cases = [
        // Wrong aud
        sign(claims: {'aud': 'wrong'}, keyPem: privatePem),
        // Wrong iss
        sign(claims: {'iss': 'https://wrong.com'}, keyPem: privatePem),
        // Expired exp
        sign(claims: {'exp': nowSec - 10}, keyPem: privatePem),
        // Future iat
        sign(claims: {'iat': nowSec + 600}, keyPem: privatePem),
        // Empty sub
        sign(claims: {'sub': ''}, keyPem: privatePem),
        // Unknown kid
        sign(kid: 'k2', keyPem: privatePem),
        // Signed with other key
        sign(keyPem: otherKeyPem),
        // HS256 token
        JWT(
          {'sub': 'u1'},
          header: {'kid': 'k1'},
        ).sign(SecretKey(certPem), algorithm: JWTAlgorithm.HS256),
        // Garbage string
        'abc',
      ];

      for (final token in cases) {
        final result = await verifier.verify(token);
        expect(result, isNull, reason: 'Failed for token: $token');
      }
    });

    test('fetcher is called only once for multiple verifications', () async {
      int callCount = 0;
      final verifier = FirebaseTokenVerifier(
        projectId: projectId,
        fetchCertificates: () async {
          callCount++;
          return {'k1': certPem};
        },
      );

      final token = sign(keyPem: privatePem);

      await verifier.verify(token);
      await verifier.verify(token);

      expect(callCount, 1);
    });
  });
}
