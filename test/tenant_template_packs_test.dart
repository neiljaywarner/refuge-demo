import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

void _assertMatchesTenantSchema(Map<String, dynamic> pack, Map<String, dynamic> schema) {
  final requiredTop = (schema['required'] as List<dynamic>).cast<String>();
  for (final key in requiredTop) {
    expect(pack.containsKey(key), isTrue, reason: 'Missing required top-level key "$key".');
  }
  expect(pack['schemaVersion'], 1);

  final tenant = pack['tenant'] as Map<String, dynamic>;
  expect((tenant['slug'] as String).trim(), isNotEmpty);
  expect((tenant['displayName'] as String).trim(), isNotEmpty);
  final colors = tenant['colors'] as Map<String, dynamic>;
  expect(colors['primary'], isA<String>());
  expect(colors['surface'], isA<String>());

  final features = pack['features'] as Map<String, dynamic>;
  for (final flag in const ['community', 'directMessages', 'calls', 'clubs', 'courses']) {
    expect(features[flag], isA<bool>());
  }

  final props = schema['properties'] as Map<String, dynamic>;
  final spacesSchema = ((props['spaces'] as Map<String, dynamic>)['items'] as Map<String, dynamic>);
  final spaceProps = spacesSchema['properties'] as Map<String, dynamic>;
  final requiredSpaceKeys = (spacesSchema['required'] as List<dynamic>).cast<String>();
  final allowedVis = (spaceProps['visibility'] as Map<String, dynamic>)['enum'] as List<dynamic>;
  final allowedWho = (spaceProps['whoCanPost'] as Map<String, dynamic>)['enum'] as List<dynamic>;

  final spaces = pack['spaces'] as List<dynamic>;
  expect(spaces, isNotEmpty);
  for (final raw in spaces) {
    final space = raw as Map<String, dynamic>;
    for (final key in requiredSpaceKeys) {
      expect(space.containsKey(key), isTrue, reason: 'Space missing "$key".');
    }
    expect(allowedVis, contains(space['visibility']));
    expect(allowedWho, contains(space['whoCanPost']));
  }
}

void main() {
  group('Tenant template schema (#62) & auxano-guild pack (#81)', () {
    test('maker and auxano-guild packs validate against tenant_template.schema.json', () {
      final schema =
          jsonDecode(
                File('packages/refuge_core/schema/tenant_template.schema.json').readAsStringSync(),
              )
              as Map<String, dynamic>;
      final maker =
          jsonDecode(File('tenants/maker/template.json').readAsStringSync())
              as Map<String, dynamic>;
      final auxano =
          jsonDecode(File('tenants/auxano-guild/template.json').readAsStringSync())
              as Map<String, dynamic>;

      _assertMatchesTenantSchema(maker, schema);
      _assertMatchesTenantSchema(auxano, schema);

      final makerSpaces = (maker['spaces'] as List<dynamic>).cast<Map<String, dynamic>>();
      final makerNames = makerSpaces.map((s) => (s['name'] as String).toLowerCase()).toSet();
      expect(makerNames, isNot(contains('prayer')));

      final roles = auxano['roles'] as Map<String, dynamic>;
      expect(roles.keys, containsAll(const ['educator', 'facilitator', 'learner']));

      final spacesByKey = {
        for (final raw in (auxano['spaces'] as List<dynamic>).cast<Map<String, dynamic>>())
          raw['key'] as String: raw,
      };
      expect(spacesByKey['courses']?['visibility'], 'members');
      expect(spacesByKey['announcements']?['visibility'], 'members');
      expect(spacesByKey['announcements']?['whoCanPost'], 'admins');
      expect(spacesByKey['cohorts-groups']?['visibility'], 'private');
      expect(spacesByKey['prayer']?['name'], 'Prayer');
    });

    test('packages/refuge_core stays neutral with zero Auxano or Prayer strings', () {
      final coreEntities = Directory('packages/refuge_core').listSync(recursive: true);
      for (final entity in coreEntities) {
        if (entity is! File) continue;
        final normalizedPath = entity.path.replaceAll('\\', '/');
        if (!normalizedPath.contains('/lib/') && !normalizedPath.contains('/schema/')) continue;
        final lower = entity.readAsStringSync().toLowerCase();
        expect(lower, isNot(contains('auxano')), reason: normalizedPath);
        expect(lower, isNot(contains('prayer')), reason: normalizedPath);
      }
    });
  });
}
