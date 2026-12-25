import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

import '../tool/community_pack_support.dart';

void _assertMatchesTenantSchema(Map<String, dynamic> pack, Map<String, dynamic> schema) {
  final requiredTop = (schema['required'] as List<dynamic>).cast<String>();
  for (final key in requiredTop) {
    expect(pack.containsKey(key), isTrue, reason: 'Missing required top-level key "$key".');
  }
  expect(pack['schemaVersion'], 1);

  final tenant = pack['tenant'] as Map<String, dynamic>;
  expect((tenant['slug'] as String).trim(), isNotEmpty);
  expect((tenant['displayName'] as String).trim(), isNotEmpty);
  expect((tenant['locale'] as String).trim().length, greaterThanOrEqualTo(2));

  final colors = tenant['colors'] as Map<String, dynamic>;
  expect(colors['primary'], matches(RegExp(r'^#[0-9A-F]{6}$')));
  expect(colors['surface'], matches(RegExp(r'^#[0-9A-F]{6}$')));

  final features = pack['features'] as Map<String, dynamic>;
  for (final flag in const ['community', 'directMessages', 'calls', 'clubs', 'courses']) {
    expect(features[flag], isA<bool>());
  }

  final roles = pack['roles'] as Map<String, dynamic>;
  expect(roles, isNotEmpty);
  for (final entry in roles.entries) {
    expect(entry.key.trim(), isNotEmpty);
    expect(entry.value, isA<String>());
    expect((entry.value as String).trim(), isNotEmpty);
  }

  final props = schema['properties'] as Map<String, dynamic>;
  final categoriesSchema =
      (props['categories'] as Map<String, dynamic>)['items'] as Map<String, dynamic>;
  final requiredCategoryKeys = (categoriesSchema['required'] as List<dynamic>).cast<String>();
  final categories = pack['categories'] as List<dynamic>;
  expect(categories, isNotEmpty);
  for (final raw in categories) {
    final category = raw as Map<String, dynamic>;
    for (final key in requiredCategoryKeys) {
      expect(category.containsKey(key), isTrue, reason: 'Category missing "$key".');
    }
    expect((category['key'] as String).trim(), isNotEmpty);
    expect((category['name'] as String).trim(), isNotEmpty);
    expect(category['position'], isA<int>());
    expect(category['position'] as int, greaterThanOrEqualTo(0));
  }

  final spacesSchema = (props['spaces'] as Map<String, dynamic>)['items'] as Map<String, dynamic>;
  final spaceProps = spacesSchema['properties'] as Map<String, dynamic>;
  final requiredSpaceKeys = (spacesSchema['required'] as List<dynamic>).cast<String>();
  final allowedKinds = (spaceProps['kind'] as Map<String, dynamic>)['enum'] as List<dynamic>;
  final allowedVis = (spaceProps['visibility'] as Map<String, dynamic>)['enum'] as List<dynamic>;
  final allowedWho = (spaceProps['whoCanPost'] as Map<String, dynamic>)['enum'] as List<dynamic>;

  final spaces = pack['spaces'] as List<dynamic>;
  expect(spaces, isNotEmpty);
  for (final raw in spaces) {
    final space = raw as Map<String, dynamic>;
    for (final key in requiredSpaceKeys) {
      expect(space.containsKey(key), isTrue, reason: 'Space missing "$key".');
    }
    expect(allowedKinds, contains(space['kind']));
    expect(allowedVis, contains(space['visibility']));
    expect(allowedWho, contains(space['whoCanPost']));
    expect(space['pinned'], isA<bool>());
    expect(space['position'], isA<int>());
    expect(space['position'] as int, greaterThanOrEqualTo(0));
  }

  final rhythm = pack['weekly_rhythm'] as Map<String, dynamic>;
  final rhythmSchema = props['weekly_rhythm'] as Map<String, dynamic>;
  final rhythmProps = rhythmSchema['properties'] as Map<String, dynamic>;
  final requiredRhythmKeys = (rhythmSchema['required'] as List<dynamic>).cast<String>();
  for (final key in requiredRhythmKeys) {
    expect(rhythm.containsKey(key), isTrue, reason: 'weekly_rhythm missing "$key".');
  }
  expect(rhythm['provenanceId'] as String, startsWith('system:'));
  final allowedRhythmKinds = (rhythmProps['kind'] as Map<String, dynamic>)['enum'] as List<dynamic>;
  expect(allowedRhythmKinds, contains(rhythm['kind']));
  expect((rhythm['title'] as String).trim(), isNotEmpty);
  expect((rhythm['summary'] as String).trim(), isNotEmpty);
  expect(rhythm['weekday'], inInclusiveRange(1, 7));
  expect(rhythm['hourUtc'], inInclusiveRange(0, 23));
  expect(rhythm['minuteUtc'], inInclusiveRange(0, 59));
  if (rhythm.containsKey('ctaLabel')) {
    expect((rhythm['ctaLabel'] as String).trim(), isNotEmpty);
  }
}

void main() {
  final schema =
      jsonDecode(File('packages/refuge_core/schema/tenant_template.schema.json').readAsStringSync())
          as Map<String, dynamic>;

  group('tool/create_community_pack.dart support (#167, #159, #200)', () {
    test('all named calm palettes meet WCAG 2.1 AA >= 4.5:1 contrast', () {
      expect(wcagContrastRatio('#000000', '#FFFFFF'), closeTo(21.0, 0.01));
      for (final entry in namedCalmPalettes.entries) {
        final ratio = wcagContrastRatio(entry.value.primary, entry.value.surface);
        expect(ratio, greaterThanOrEqualTo(minWcagContrastRatio), reason: entry.key);
      }
    });

    test('generates schema-valid template.json for every weekly_rhythm kind', () {
      for (final rhythm in supportedRhythmKinds) {
        final options = CommunityPackOptions.fromArgs([
          '--slug',
          'harbor-$rhythm'.replaceAll('_', '-'),
          '--name',
          'Harbor Community',
          '--palette',
          'calm-teal',
          '--rhythm',
          rhythm,
        ]);
        final generated = generateCommunityPack(options);
        final decoded = jsonDecode(generated.formattedJson) as Map<String, dynamic>;
        _assertMatchesTenantSchema(decoded, schema);
        expect(findCrossTenantLeakViolations(generated.formattedJson), isEmpty);
        expect(decoded['seedPack'], isNull);
        expect(generated.contrastRatio, greaterThanOrEqualTo(minWcagContrastRatio));
      }
    });

    test('rejects low-contrast custom primary/surface pairs below 4.5:1', () {
      final options = CommunityPackOptions.fromArgs([
        '--slug',
        'washed-out-club',
        '--name',
        'Washed Out Club',
        '--palette',
        '#CBD5E1,#FFFFFF',
        '--rhythm',
        'pace_schedule',
      ]);

      expect(
        () => generateCommunityPack(options),
        throwsA(
          isA<CommunityPackValidationException>().having(
            (e) => e.message,
            'message',
            allOf(contains('WCAG contrast ratio'), contains('4.5:1')),
          ),
        ),
      );
    });

    test('rejects cross-tenant tokens, newline-evasion attempts, synthetic emails, and keys', () {
      const syntheticLocal = 'member';
      const syntheticDomain = 'example.org';
      final cases = <(String label, String input)>[
        ('northstar brand', 'Northstar Copy Club'),
        ('newline-separated northstar', 'Harbor\nNorthstar'),
        ('newline-separated maker collective', 'Maker\nCollective'),
        ('auxano brand', 'Auxano Mirror Group'),
        ('synthetic email address', 'Contact $syntheticLocal@$syntheticDomain'),
        ('secret key prefix', 'Key sk_live_placeholder'),
      ];
      for (final (label, badName) in cases) {
        final options = CommunityPackOptions.fromArgs([
          '--slug',
          'clean-slug',
          '--name',
          badName,
          '--palette',
          'warm-slate',
          '--rhythm',
          'study_episode',
        ]);
        expect(
          () => generateCommunityPack(options),
          throwsA(
            isA<CommunityPackValidationException>().having(
              (e) => e.message,
              'message',
              contains('Cross-tenant leak guard'),
            ),
          ),
          reason: label,
        );
      }
    });

    test('CLI writes valid template.json and rejects bad contrast without creating file', () async {
      final tempDir = await Directory.systemTemp.createTemp('refuge_pack_test_');
      addTearDown(() => tempDir.delete(recursive: true));

      final validPath = '${tempDir.path}/lakeside-runners/template.json';
      final ok = await Process.run(Platform.resolvedExecutable, [
        'run',
        'tool/create_community_pack.dart',
        '--slug',
        'lakeside-runners',
        '--name',
        'Lakeside Runners',
        '--palette',
        'lakeside-blue',
        '--rhythm',
        'pace_schedule',
        '--out',
        validPath,
      ]);
      expect(ok.exitCode, 0, reason: ok.stderr.toString());
      expect(ok.stdout.toString(), contains('zero cross-tenant leaks'));

      final written = File(validPath);
      expect(written.existsSync(), isTrue);
      final decoded = jsonDecode(written.readAsStringSync()) as Map<String, dynamic>;
      _assertMatchesTenantSchema(decoded, schema);
      expect(findCrossTenantLeakViolations(written.readAsStringSync()), isEmpty);

      final rejectedPath = '${tempDir.path}/bad-contrast/template.json';
      final bad = await Process.run(Platform.resolvedExecutable, [
        'run',
        'tool/create_community_pack.dart',
        '--slug',
        'bad-contrast',
        '--name',
        'Bad Contrast Club',
        '--palette',
        '#94A3B8,#F8FAFC',
        '--rhythm',
        'tee_sheet',
        '--out',
        rejectedPath,
      ]);
      expect(bad.exitCode, 64);
      expect(bad.stderr.toString(), contains('WCAG contrast ratio'));
      expect(File(rejectedPath).existsSync(), isFalse);
    });
  });
}
