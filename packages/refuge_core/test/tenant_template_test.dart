import 'dart:convert';
import 'dart:io';

import 'package:refuge_core/refuge_core.dart';
import 'package:test/test.dart';

void main() {
  group('TenantTemplate & Space models (#63)', () {
    test('parses committed auxano-guild template.json and round-trips cleanly', () {
      final candidates = [
        File('tenants/auxano-guild/template.json'),
        File('../../tenants/auxano-guild/template.json'),
      ];
      final file = candidates.firstWhere((f) => f.existsSync());
      final template = TenantTemplate.fromJsonString(file.readAsStringSync());

      expect(template.schemaVersion, 1);
      expect(template.tenant.slug, 'auxano-guild');
      expect(template.tenant.colors.primary, '#1E3A5F');
      expect(template.features.courses, isTrue);
      expect(template.features.calls, isFalse);
      expect(template.roleAliases['educator'], 'Educator');
      expect(template.spaces, hasLength(4));

      final roundTripped = TenantTemplate.fromJson(template.toJson());
      expect(roundTripped.tenant.displayName, template.tenant.displayName);
      expect(roundTripped.spaces.map((s) => s.slug), template.spaces.map((s) => s.slug));
    });

    test(
      'built-in makerTenantTemplate applies pinned-first ordering and hides archived spaces',
      () {
        final archived = makerTenantTemplate.spaces.last.copyWith(
          archivedAt: DateTime.utc(2026, 12, 1),
        );
        final custom = TenantTemplate(
          schemaVersion: 1,
          tenant: makerTenantTemplate.tenant,
          features: makerTenantTemplate.features,
          roleAliases: makerTenantTemplate.roleAliases,
          categories: [
            const SpaceCategory(id: 'updates', slug: 'updates', name: 'Updates', position: 2),
            const SpaceCategory(id: 'makers', slug: 'makers', name: 'Makers', position: 0),
          ],
          spaces: [
            const Space(
              id: 'space-unpinned',
              slug: 'workbench',
              name: 'Workbench',
              emoji: '🔧',
              description: 'Build logs and tool questions.',
              kind: .discussion,
              categoryId: 'makers',
              position: 0,
              pinned: false,
              visibility: .members,
              whoCanPost: .members,
            ),
            const Space(
              id: 'space-pinned',
              slug: 'show-and-tell',
              name: 'Show & Tell',
              emoji: '✨',
              description: 'Share finished builds and sketches.',
              kind: .feed,
              categoryId: 'makers',
              position: 3,
              pinned: true,
              visibility: .members,
              whoCanPost: .members,
            ),
            archived,
          ],
        );

        final applied = custom.applyTo();
        expect(applied.categories.map((c) => c.slug), ['makers', 'updates']);
        expect(applied.spaces.map((s) => s.slug), ['show-and-tell', 'workbench']);

        final withArchived = custom.applyTo(includeArchived: true);
        expect(withArchived.spaces, hasLength(3));
        expect(SpaceRole.values.map((r) => r.name), ['owner', 'admin', 'moderator', 'member']);
      },
    );

    test('rejects invalid schemaVersion, missing slug, bad hex colors, and unknown enums', () {
      final valid = makerTenantTemplate.toJson();

      expect(
        () => TenantTemplate.fromJson({...valid, 'schemaVersion': 2}),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => TenantTemplate.fromJson({
          ...valid,
          'tenant': {...(valid['tenant']! as Map<String, Object?>), 'slug': '   '},
        }),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => TenantTemplate.fromJson({
          ...valid,
          'tenant': {
            ...(valid['tenant']! as Map<String, Object?>),
            'colors': {'primary': 'not-a-hex', 'surface': '#FFFFFF'},
          },
        }),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => TenantTemplate.fromJson({...valid, 'spaces': <Object?>[]}),
        throwsA(isA<FormatException>()),
      );
    });

    test('DemoPost resolves space display name from Space list while keeping legacy fallback', () {
      final spaces = makerTenantTemplate.applyTo().spaces;
      final firstSpace = spaces.first;
      final post = DemoPost.fromJson({
        'id': 'post-1',
        'authorId': 'p1',
        'authorName': 'Alex',
        'authorHandle': '@alex',
        'spaceId': firstSpace.id,
        'title': 'Lathe jig',
        'body': 'Cut clean tenons today.',
        'createdAt': '2026-12-24T12:00:00Z',
      });

      expect(post.spaceId, firstSpace.id);
      expect(post.resolveSpaceName(spaces), firstSpace.name);

      final roundTripped = DemoPost.fromJson(
        jsonDecode(jsonEncode(post.toJson())) as Map<String, dynamic>,
      );
      expect(roundTripped.spaceId, firstSpace.id);

      final legacy = DemoPost.fromJson({
        'id': 'post-legacy',
        'authorId': 'p1',
        'authorName': 'Alex',
        'authorHandle': '@alex',
        'spaceName': 'Show & Tell',
        'title': 'Legacy payload',
        'body': 'Still parses without spaceId.',
        'createdAt': '2026-12-24T12:00:00Z',
      });
      expect(legacy.spaceId, isNull);
      expect(legacy.resolveSpaceName(spaces), 'Show & Tell');
    });
  });

  group('WeeklyRhythmConfig & rolling schedule helper (#157, #164)', () {
    test('parses weekly_rhythm preset from TenantTemplate with system provenanceId', () {
      final payload = {
        ...makerTenantTemplate.toJson(),
        'weekly_rhythm': {
          'provenanceId': 'system:rhythm:open-shop',
          'kind': 'watch_party',
          'title': 'Thursday Open Bench & Live Demo',
          'summary': 'Bring one project in progress for a calm 30-minute show-and-tell.',
          'weekday': DateTime.thursday,
          'hourUtc': 19,
          'minuteUtc': 30,
          'ctaLabel': 'RSVP Going',
          'callRoomId': 'open-bench-weekly',
          'links': [
            {'label': 'Session Notes', 'url': 'https://demo.refugesite.com/notes'},
          ],
        },
      };

      final parsed = TenantTemplate.fromJson(payload);
      final rhythm = parsed.weeklyRhythm!;
      expect(rhythm.provenanceId, 'system:rhythm:open-shop');
      expect(rhythm.kind, WeeklyRhythmKind.watchParty);
      expect(rhythm.links.single.label, 'Session Notes');

      final reserialized = TenantTemplate.fromJson(parsed.toJson());
      expect(reserialized.weeklyRhythm?.callRoomId, 'open-bench-weekly');
    });

    test('rejects non-system provenanceId or out-of-range weekday/time values', () {
      expect(
        () => WeeklyRhythmConfig.fromJson({
          'provenanceId': 'alex_member',
          'kind': 'study_episode',
          'title': 'Bad provenance',
          'summary': 'Missing system: prefix.',
          'weekday': 4,
          'hourUtc': 18,
          'minuteUtc': 0,
        }),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => WeeklyRhythmConfig.fromJson({
          'provenanceId': 'system:rhythm:bad-day',
          'kind': 'pace_schedule',
          'title': 'Bad weekday',
          'summary': 'Weekday 9 is invalid.',
          'weekday': 9,
          'hourUtc': 12,
          'minuteUtc': 0,
        }),
        throwsA(isA<FormatException>()),
      );
    });

    test('rolls past and boundary timestamps forward to the next upcoming session (#164)', () {
      const rhythm = WeeklyRhythmConfig(
        provenanceId: 'system:rhythm:thursday-session',
        kind: .studyEpisode,
        title: 'Weekly Session',
        summary: 'Auto-rolling weekly gathering.',
        weekday: DateTime.thursday,
        hourUtc: 19,
        minuteUtc: 30,
      );

      // Same Thursday (2026-12-24 is a Thursday!) before 19:30 UTC -> stays 2026-12-24 19:30 UTC.
      final beforeOnSameDay = DateTime.utc(2026, 12, 24, 18, 0);
      expect(rhythm.nextSessionUtc(beforeOnSameDay), DateTime.utc(2026, 12, 24, 19, 30));

      // Exact boundary 2026-12-24 19:30 UTC -> rolls 7 days forward to 2026-12-31 19:30 UTC.
      final exactBoundary = DateTime.utc(2026, 12, 24, 19, 30);
      expect(rhythm.nextSessionUtc(exactBoundary), DateTime.utc(2026, 12, 31, 19, 30));

      // Sunday 2026-12-27 -> rolls forward to Thursday 2026-12-31 19:30 UTC.
      final sundayAfter = DateTime.utc(2026, 12, 27, 9, 15);
      expect(rhythm.nextSessionUtc(sundayAfter), DateTime.utc(2026, 12, 31, 19, 30));
    });
  });

  group('Zero cross-tenant & trademark leak guard (#63)', () {
    test('new tenant_template and weekly_rhythm modules contain zero banned tenant strings', () {
      final banned = [
        'belong',
        'bema',
        'auxano',
        'northstar',
        'church',
        'congregation',
        'prayer',
        'hybe',
        'weverse',
      ];
      final roots = [
        File('lib/src/tenant_template.dart'),
        File('lib/src/weekly_rhythm.dart'),
        File('packages/refuge_core/lib/src/tenant_template.dart'),
        File('packages/refuge_core/lib/src/weekly_rhythm.dart'),
      ].where((f) => f.existsSync()).toList();

      expect(roots, isNotEmpty);
      for (final file in roots) {
        final lower = file.readAsStringSync().toLowerCase();
        for (final word in banned) {
          expect(
            RegExp('\\b$word\\b').hasMatch(lower),
            isFalse,
            reason: '${file.path} leaked banned tenant/trademark token "$word"',
          );
        }
      }
    });
  });
}
