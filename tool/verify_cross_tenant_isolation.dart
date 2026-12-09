import 'dart:convert';
import 'dart:io';

/// Verifies HTTP seed, PowerSync batch write/read, and collision isolation
/// between two separately configured Serverpod demo containers.
Future<void> main(List<String> args) async {
  final tenantA = _argValue(args, '--tenant-a');
  final tenantB = _argValue(args, '--tenant-b');
  if (tenantA == null || tenantB == null) {
    stderr.writeln(
      'Usage: dart run tool/verify_cross_tenant_isolation.dart '
      '--tenant-a <url> --tenant-b <url>',
    );
    exitCode = 64;
    return;
  }

  await _verifyFeatureSpec();

  final client = HttpClient();
  try {
    await _verifyStatus(client, tenantA, expectedFlavor: 'demo', expectedDb: 'refuge_demo');
    await _verifyStatus(client, tenantB, expectedFlavor: 'bemademo', expectedDb: 'bema_demo');
    await _verifyInitialSeeds(client, tenantA, tenantB);
    await _verifyBatchIsolation(client, tenantA, tenantB);
    stdout.writeln('Cross-tenant HTTP batch & seed isolation verified.');
  } finally {
    client.close(force: true);
  }
}

String? _argValue(List<String> args, String flag) {
  for (var i = 0; i + 1 < args.length; i++) {
    if (args[i] == flag) return args[i + 1];
  }
  return null;
}

Future<void> _verifyFeatureSpec() async {
  final feature = await File('features/cross_tenant_isolation.feature').readAsString();
  const requiredPhrases = [
    'Separate tenant seeds never leak Tenant A brand strings into Tenant B',
    'PowerSync batch upload stays isolated per tenant even on colliding row ids',
    'Postgres roles and PowerSync replication publications enforce strict DB boundaries',
  ];
  for (final phrase in requiredPhrases) {
    if (!feature.contains(phrase)) {
      throw StateError('Feature file is missing scenario: $phrase');
    }
  }
}

Future<void> _verifyStatus(
  HttpClient client,
  String baseUrl, {
  required String expectedFlavor,
  required String expectedDb,
}) async {
  final res = await _getJson(client, '$baseUrl/status');
  _expect(res.status == 200, '$baseUrl/status returned ${res.status}');
  final data = res.jsonMap;
  _expect(data['flavor'] == expectedFlavor, 'Expected flavor $expectedFlavor, got $data');
  _expect(data['database'] == expectedDb, 'Expected database $expectedDb, got $data');
}

Future<void> _verifyInitialSeeds(HttpClient client, String tenantA, String tenantB) async {
  final snapA = (await _getJson(client, '$tenantA/api/v1/snapshot')).raw;
  final snapB = (await _getJson(client, '$tenantB/api/v1/snapshot')).raw;
  _expect(snapA.contains('Northstar Maker Collective'), 'Tenant A snapshot missing demo seed.');
  _expect(snapB.contains('Study Group Demo'), 'Tenant B snapshot missing neutral seed.');

  final lowerB = snapB.toLowerCase();
  for (final leaked in const ['northstar', 'maker collective', 'show & tell']) {
    _expect(!lowerB.contains(leaked), 'Tenant B snapshot leaked Tenant A token "$leaked".');
  }
}

Future<void> _verifyBatchIsolation(HttpClient client, String tenantA, String tenantB) async {
  const sharedId = 'iso-shared-post-1';
  const bodyA = 'Tenant A isolated batch note';
  const bodyB = 'Tenant B isolated batch note';

  final putA = await _postJson(client, '$tenantA/api/v1/sync/batch', {
    'crud': [
      {
        'op': 'PUT',
        'table': 'demo_posts',
        'id': sharedId,
        'opData': {'spaceName': 'Show & Tell', 'title': 'Isolation A', 'body': bodyA},
      },
    ],
  });
  _expect(putA.status == 200 && putA.jsonMap['applied'] == 1, 'Tenant A batch PUT failed.');

  final postsA1 = _posts(await _getJson(client, '$tenantA/api/v1/snapshot'));
  final postsB1 = _posts(await _getJson(client, '$tenantB/api/v1/snapshot'));
  _expect(
    postsA1.where((p) => p['id'] == sharedId && p['body'] == bodyA).length == 1,
    'Tenant A snapshot missing isolated batch post.',
  );
  _expect(
    postsB1.every((p) => p['id'] != sharedId && p['body'] != bodyA),
    'Tenant B snapshot leaked Tenant A batch post.',
  );

  final retryA = await _postJson(client, '$tenantA/api/v1/sync/batch', {
    'crud': [
      {
        'op': 'PUT',
        'table': 'demo_posts',
        'id': sharedId,
        'opData': {'spaceName': 'Show & Tell', 'title': 'Isolation A', 'body': bodyA},
      },
    ],
  });
  _expect(retryA.status == 200, 'Idempotent retry PUT failed.');
  final postsA2 = _posts(await _getJson(client, '$tenantA/api/v1/snapshot'));
  _expect(
    postsA2.where((p) => p['id'] == sharedId).length == 1,
    'Duplicate batch PUT created multiple rows.',
  );

  final putB = await _postJson(client, '$tenantB/api/v1/sync/batch', {
    'crud': [
      {
        'op': 'PUT',
        'table': 'demo_posts',
        'id': sharedId,
        'opData': {'spaceName': 'Weekly Discussion', 'title': 'Isolation B', 'body': bodyB},
      },
    ],
  });
  _expect(putB.status == 200 && putB.jsonMap['applied'] == 1, 'Tenant B colliding PUT failed.');

  final postsA3 = _posts(await _getJson(client, '$tenantA/api/v1/snapshot'));
  final postsB3 = _posts(await _getJson(client, '$tenantB/api/v1/snapshot'));
  _expect(
    postsA3.singleWhere((p) => p['id'] == sharedId)['body'] == bodyA,
    'Tenant B write altered Tenant A row with same id.',
  );
  _expect(
    postsB3.singleWhere((p) => p['id'] == sharedId)['body'] == bodyB,
    'Tenant B did not store its own colliding row.',
  );

  final disallowed = await _postJson(client, '$tenantA/api/v1/sync/batch', {
    'crud': [
      {'op': 'DELETE', 'table': 'demo_personas', 'id': 'demo-persona-1'},
    ],
  });
  _expect(
    disallowed.status == 400,
    'Disallowed table returned ${disallowed.status}, expected 400.',
  );

  final deleteB = await _postJson(client, '$tenantB/api/v1/sync/batch', {
    'crud': [
      {'op': 'DELETE', 'table': 'demo_posts', 'id': sharedId},
    ],
  });
  _expect(deleteB.status == 200, 'Tenant B delete failed.');

  final postsA4 = _posts(await _getJson(client, '$tenantA/api/v1/snapshot'));
  final postsB4 = _posts(await _getJson(client, '$tenantB/api/v1/snapshot'));
  _expect(
    postsA4.singleWhere((p) => p['id'] == sharedId)['body'] == bodyA,
    'Tenant B DELETE affected Tenant A row.',
  );
  _expect(postsB4.every((p) => p['id'] != sharedId), 'Tenant B DELETE failed to remove its row.');

  final deleteA = await _postJson(client, '$tenantA/api/v1/sync/batch', {
    'crud': [
      {'op': 'DELETE', 'table': 'demo_posts', 'id': sharedId},
    ],
  });
  _expect(deleteA.status == 200, 'Tenant A cleanup delete failed.');
}

List<Map<String, Object?>> _posts(_HttpResult result) {
  _expect(result.status == 200, 'Snapshot returned ${result.status}');
  final rawPosts = result.jsonMap['posts'];
  _expect(rawPosts is List, 'Snapshot missing posts array.');
  return [for (final item in rawPosts! as List<Object?>) _stringKeyMap(item)];
}

const _httpTimeout = Duration(seconds: 15);

Future<_HttpResult> _getJson(HttpClient client, String url) => () async {
  final request = await client.getUrl(Uri.parse(url));
  final response = await request.close();
  final raw = await utf8.decoder.bind(response).join();
  return _HttpResult(response.statusCode, raw);
}().timeout(_httpTimeout);

Future<_HttpResult> _postJson(HttpClient client, String url, Map<String, Object?> payload) =>
    () async {
      final request = await client.postUrl(Uri.parse(url));
      request.headers.contentType = ContentType.json;
      request.write(jsonEncode(payload));
      final response = await request.close();
      final raw = await utf8.decoder.bind(response).join();
      return _HttpResult(response.statusCode, raw);
    }().timeout(_httpTimeout);

Map<String, Object?> _stringKeyMap(Object? decoded) {
  if (decoded is! Map) throw StateError('Expected JSON object, got $decoded');
  return decoded.map((key, value) => MapEntry(key.toString(), value));
}

void _expect(bool condition, String message) {
  if (!condition) throw StateError(message);
}

class _HttpResult {
  const _HttpResult(this.status, this.raw);
  final int status;
  final String raw;

  Map<String, Object?> get jsonMap => _stringKeyMap(jsonDecode(raw));
}
