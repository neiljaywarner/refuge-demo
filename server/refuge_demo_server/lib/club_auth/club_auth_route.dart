import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:serverpod/serverpod.dart';

import 'club_auth_service.dart';

/// HTTP adapter for /api/v1/club-auth/**.
class ClubAuthRoute extends Route {
  /// Creates a new instance of [ClubAuthRoute].
  ClubAuthRoute(this.service) : super(methods: const {.get, .post, .put, .delete});

  /// The service handling authentication logic.
  final ClubAuthService? service;

  @override
  FutureOr<Result> handleCall(Session session, Request request) async {
    if (service == null) {
      return Response(
        503,
        headers: Headers.fromMap({
          'cache-control': ['private, no-store'],
        }),
        body: Body.fromString(
          jsonEncode({'error': 'auth_not_configured'}),
          mimeType: MimeType.json,
        ),
      );
    }

    const prefix = '/api/v1/club-auth/';
    final path = request.url.path.startsWith(prefix)
        ? request.url.path.substring(prefix.length)
        : '';

    final method = request.method.name.toUpperCase();
    final authorization = request.headers['authorization']?.singleOrNull;

    if (request.body.contentLength != null && request.body.contentLength! > 4096) {
      return Response(
        413,
        headers: Headers.fromMap({
          'cache-control': ['private, no-store'],
        }),
        body: Body.fromString(jsonEncode({'error': 'too_large'}), mimeType: MimeType.json),
      );
    }

    final bodyString = await request.readAsString();
    if (bodyString.length > 4096) {
      return Response(
        413,
        headers: Headers.fromMap({
          'cache-control': ['private, no-store'],
        }),
        body: Body.fromString(jsonEncode({'error': 'too_large'}), mimeType: MimeType.json),
      );
    }

    final reply = await service!.handle(
      method: method,
      path: path,
      authorization: authorization,
      body: bodyString,
    );

    return Response(
      reply.status,
      headers: Headers.fromMap({
        'cache-control': ['private, no-store'],
      }),
      body: Body.fromString(jsonEncode(reply.body), mimeType: MimeType.json),
    );
  }
}

/// Fetches Google's securetoken certificates as {kid: PEM}.
Future<Map<String, String>> fetchGoogleCertificates() async {
  final client = HttpClient();
  try {
    final request = await client
        .getUrl(
          Uri.parse(
            'https://www.googleapis.com/robot/v1/metadata/x509/securetoken@system.gserviceaccount.com',
          ),
        )
        .timeout(const Duration(seconds: 10));

    final response = await request.close();

    if (response.statusCode != HttpStatus.ok) {
      throw HttpException('Failed to fetch certificates: ${response.statusCode}');
    }

    final content = await response.transform(utf8.decoder).join();
    final jsonMap = jsonDecode(content) as Map<String, dynamic>;

    return jsonMap.map((key, value) => MapEntry(key, value.toString()));
  } finally {
    client.close();
  }
}
