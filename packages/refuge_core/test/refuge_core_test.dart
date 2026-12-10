import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:refuge_core/refuge_core.dart';
import 'package:test/test.dart';

void main() {
  group('DemoFlavor & DemoPersona', () {
    test('resolves slugs safely with neutral fallback', () {
      expect(DemoFlavor.fromSlug('demo'), DemoFlavor.demo);
      expect(DemoFlavor.fromSlug('bemademo'), DemoFlavor.bemademo);
      expect(DemoFlavor.fromSlug('unknown'), DemoFlavor.demo);
      expect(DemoFlavor.fromSlug(null), DemoFlavor.demo);
    });

    test('computes initials cleanly for single and multi-word names', () {
      const twoWords = DemoPersona(
        id: '1',
        handle: '@maya',
        displayName: 'Maya Chen',
        roleLabel: 'Host',
        avatarHex: '#0F766E',
        bio: 'Bio',
      );
      const oneWord = DemoPersona(
        id: '2',
        handle: '@alex',
        displayName: 'Alex',
        roleLabel: 'Member',
        avatarHex: '#2563EB',
        bio: 'Bio',
      );
      const empty = DemoPersona(
        id: '3',
        handle: '@empty',
        displayName: '   ',
        roleLabel: 'Member',
        avatarHex: '#000000',
        bio: 'Bio',
      );
      expect(twoWords.initials, 'MC');
      expect(oneWord.initials, 'A');
      expect(empty.initials, '?');
    });

    test('demo fallback has two spaces and three seeded personas', () {
      final snapshot = fallbackSnapshot(.demo);
      final spaceNames = snapshot.posts.map((p) => p.spaceName).toSet();
      expect(spaceNames.length, greaterThanOrEqualTo(2));
      expect(spaceNames, containsAll(['Show & Tell', 'Workshop Notes']));
      expect(snapshot.personas.length, greaterThanOrEqualTo(3));
      final names = snapshot.personas.map((p) => p.displayName).toSet();
      expect(names, containsAll(['Maya Chen', 'Alex Rivera', 'Priya Nair']));
      final priya = snapshot.personas.firstWhere((p) => p.displayName == 'Priya Nair');
      expect(priya.id, 'demo-p3');
      expect(priya.handle, '@priya_makes');
    });

    test('prependPost adds new post at index 0 immutably', () {
      final base = fallbackSnapshot(.demo);
      final added = DemoPost(
        id: 'new-1',
        authorId: base.personas.first.id,
        authorName: base.personas.first.displayName,
        authorHandle: base.personas.first.handle,
        spaceName: 'Show & Tell',
        title: 'Fresh bench photo',
        body: 'Placeholder body',
        createdAt: DateTime.utc(2026, 11, 27, 23, 0),
      );
      final updated = base.prependPost(added);
      expect(updated.posts.length, base.posts.length + 1);
      expect(updated.posts.first.id, 'new-1');
    });
  });

  group('DemoDirectMessage', () {
    test('round-trips JSON and falls back on invalid createdAt', () {
      final original = DemoDirectMessage(
        id: 'dm-1',
        recipientId: 'demo-p2',
        recipientName: 'Alex Rivera',
        body: 'Can I borrow the laser jig on Saturday?',
        createdAt: DateTime.utc(2026, 11, 28, 12, 30),
      );
      final restored = DemoDirectMessage.fromJson(original.toJson());
      expect(restored.id, original.id);
      expect(restored.recipientId, original.recipientId);
      expect(restored.recipientName, original.recipientName);
      expect(restored.body, original.body);
      expect(restored.createdAt, original.createdAt);

      final missingFields = DemoDirectMessage.fromJson(<String, dynamic>{});
      expect(missingFields.id, '');
      expect(missingFields.body, '');
      expect(missingFields.createdAt, DateTime.fromMillisecondsSinceEpoch(0, isUtc: true));
    });
  });

  group('RefugeDemoApiClient', () {
    test('parses live snapshot response cleanly', () async {
      final client = RefugeDemoApiClient(
        baseUrl: 'https://demo.refugesite.com/',
        flavor: .demo,
        httpClient: MockClient((request) async {
          expect(request.url.toString(), 'https://demo.refugesite.com/api/v1/snapshot');
          return http.Response(
            jsonEncode({
              'flavor': 'demo',
              'displayName': 'Live Demo',
              'personas': [
                {
                  'id': 'p1',
                  'handle': '@tester',
                  'displayName': 'Taylor Reed',
                  'roleLabel': 'Member',
                  'avatarColor': '#0F766E',
                  'bio': 'Fictional bio',
                },
              ],
              'posts': [
                {
                  'id': 'post-1',
                  'authorId': 'p1',
                  'authorName': 'Taylor Reed',
                  'authorHandle': '@tester',
                  'spaceName': 'General',
                  'title': 'Hello world',
                  'body': 'Live DB post',
                  'createdAt': '2026-11-27T20:00:00Z',
                },
              ],
              'calls': [
                {
                  'id': 'call-1',
                  'title': 'Weekly Meetup',
                  'hostName': 'Taylor Reed',
                  'startsAt': '2026-11-30T19:00:00Z',
                  'roomCode': 'room-1',
                },
              ],
            }),
            200,
          );
        }),
      );

      final snapshot = await client.fetchSnapshot();
      expect(snapshot.isOfflineFallback, isFalse);
      expect(snapshot.displayName, 'Live Demo');
      expect(snapshot.personas.single.displayName, 'Taylor Reed');
      expect(snapshot.posts.single.title, 'Hello world');
      expect(snapshot.calls.single.roomCode, 'room-1');
      client.dispose();
    });

    test('falls back cleanly to fictional fixtures when offline', () async {
      final client = RefugeDemoApiClient(
        baseUrl: '',
        flavor: .bemademo,
        httpClient: MockClient((_) async => http.Response('error', 503)),
      );
      final snapshot = await client.fetchSnapshot();
      expect(snapshot.isOfflineFallback, isTrue);
      expect(snapshot.flavor, DemoFlavor.bemademo);
      expect(snapshot.personas, isNotEmpty);
      client.dispose();
    });

    test('falls back cleanly when live snapshot has empty personas', () async {
      final client = RefugeDemoApiClient(
        baseUrl: 'https://demo.refugesite.com',
        flavor: .demo,
        httpClient: MockClient(
          (_) async => http.Response(jsonEncode({'personas': <Object>[]}), 200),
        ),
      );
      final snapshot = await client.fetchSnapshot();
      expect(snapshot.isOfflineFallback, isTrue);
      expect(snapshot.displayName, contains('Northstar Maker Collective'));
      client.dispose();
    });
  });

  group('Coverage ratchet CLI', () {
    test('passes above baseline and fails below baseline', () {
      final scriptPath = File('tool/check_coverage_ratchet.dart').existsSync()
          ? 'tool/check_coverage_ratchet.dart'
          : '../../tool/check_coverage_ratchet.dart';
      expect(File(scriptPath).existsSync(), isTrue);

      final tmpDir = Directory.systemTemp.createTempSync('ratchet_test_');
      try {
        final baseline = File('${tmpDir.path}/baseline')..writeAsStringSync('85.0\n');
        final lcovPass = File('${tmpDir.path}/pass.info')
          ..writeAsStringSync(
            'SF:lib/src/models.dart\nLF:10\nLH:9\nend_of_record\n'
            'SF:lib/main.dart\nLF:20\nLH:0\nend_of_record\n',
          );
        final lcovFail = File('${tmpDir.path}/fail.info')
          ..writeAsStringSync('SF:lib/src/models.dart\nLF:10\nLH:7\nend_of_record\n');

        final passResult = Process.runSync(Platform.resolvedExecutable, [
          scriptPath,
          '--lcov',
          lcovPass.path,
          '--baseline',
          baseline.path,
        ]);
        expect(passResult.exitCode, 0);
        expect(passResult.stdout.toString(), contains('90.00%'));

        final failResult = Process.runSync(Platform.resolvedExecutable, [
          scriptPath,
          '--lcov',
          lcovFail.path,
          '--baseline',
          baseline.path,
        ]);
        expect(failResult.exitCode, 1);
        expect(failResult.stderr.toString(), contains('dropped below ratchet'));
      } finally {
        tmpDir.deleteSync(recursive: true);
      }
    });
  });

  group('TenantFeatureConfig & DemoSnapshot features', () {
    test('flavor defaults enable full capabilities for demo and isolate bemademo', () {
      final demo = TenantFeatureConfig.forFlavor('demo');
      expect(demo.isEnabled(.community), isTrue);
      expect(demo.isEnabled(.directMessages), isTrue);
      expect(demo.isEnabled(.calls), isTrue);
      expect(demo.isEnabled(.clubs), isTrue);
      expect(demo.isEnabled(.courses), isTrue);
      expect(demo.syncTables, containsAll(['demo_posts', 'demo_direct_messages', 'club_slots']));

      final bema = TenantFeatureConfig.forFlavor('bemademo');
      expect(bema.isEnabled(.community), isTrue);
      expect(bema.isEnabled(.directMessages), isFalse);
      expect(bema.isEnabled(.calls), isFalse);
      expect(bema.isEnabled(.clubs), isFalse);
      expect(bema.isEnabled(.courses), isTrue);
      expect(bema.syncTables, ['demo_posts', 'course_modules']);
    });

    test('fromCsv parses mixed case tokens and falls back when empty', () {
      const bemaDefault = TenantFeatureConfig(
        community: true,
        directMessages: false,
        calls: false,
        clubs: false,
        courses: true,
      );
      expect(TenantFeatureConfig.fromCsv('', fallback: bemaDefault).courses, isTrue);
      final parsed = TenantFeatureConfig.fromCsv('community, directMessages , unknown, clubs');
      expect(parsed.community, isTrue);
      expect(parsed.directMessagesEnabled, isTrue);
      expect(parsed.clubs, isTrue);
      expect(parsed.calls, isFalse);
      expect(parsed.courses, isFalse);
    });

    test('directMessagesEnabled requires community and featureForTable maps known tables', () {
      const gated = TenantFeatureConfig(community: false, directMessages: true);
      expect(gated.directMessagesEnabled, isFalse);
      expect(gated.syncTables, isNot(contains('demo_direct_messages')));
      expect(TenantFeatureConfig.featureForTable('demo_posts'), TenantFeature.community);
      expect(
        TenantFeatureConfig.featureForTable('demo_direct_messages'),
        TenantFeature.directMessages,
      );
      expect(TenantFeatureConfig.featureForTable('demo_calls'), TenantFeature.calls);
      expect(TenantFeatureConfig.featureForTable('club_slots'), TenantFeature.clubs);
      expect(TenantFeatureConfig.featureForTable('club_signups'), TenantFeature.clubs);
      expect(TenantFeatureConfig.featureForTable('course_modules'), TenantFeature.courses);
      expect(TenantFeatureConfig.featureForTable('demo_personas'), isNull);
    });

    test('fromJson/toJson and DemoSnapshot preserve explicit or flavor-default flags', () {
      final fromSnake = TenantFeatureConfig.fromJson(const {
        'community': true,
        'direct_messages': false,
        'calls': false,
        'clubs': true,
        'courses': false,
      });
      expect(fromSnake.toJson(), {
        'community': true,
        'directMessages': false,
        'calls': false,
        'clubs': true,
        'courses': false,
      });
      expect(TenantFeatureConfig.fromJson('not-a-map').clubs, isTrue);

      final snapshot = DemoSnapshot.fromJson(const {
        'flavor': 'bemademo',
        'displayName': 'Study Group',
        'personas': <Object>[],
        'posts': <Object>[],
        'calls': <Object>[],
        'features': {'community': true, 'directMessages': false, 'calls': false, 'clubs': false},
      });
      expect(snapshot.features.directMessagesEnabled, isFalse);
      expect(snapshot.features.courses, isTrue);
      final updated = snapshot.prependPost(
        DemoPost(
          id: 'p-1',
          authorId: 'a-1',
          authorName: 'Alex',
          authorHandle: '@alex',
          spaceName: 'Discussion',
          title: 'Hello',
          body: 'World',
          createdAt: DateTime.utc(2026, 12, 8),
        ),
      );
      expect(updated.features.directMessagesEnabled, isFalse);
    });
  });

  group('ProposedOffer', () {
    test('locks proposed pricing, disclaimer, coming-soon copy, and JSON', () {
      expect(ProposedOffer.monthlyPriceUsd, 49);
      expect(ProposedOffer.priceLabel, r'$49/mo');
      expect(ProposedOffer.isProposed, isTrue);
      expect(ProposedOffer.headline, r'$49/mo (proposed) for a ministry or community.');
      expect(ProposedOffer.disclaimer, 'Nothing is for sale yet, and pricing may change.');
      expect(ProposedOffer.comingSoonLabel, 'Coming soon');
      expect(ProposedOffer.pilotCtaLabel, 'Start a pilot (Coming soon)');
      expect(ProposedOffer.comingSoonSnackbar, 'Contact is coming soon. Thanks for your interest!');
      expect(ProposedOffer.roadmapNow, ['Spaces', 'Feed']);
      expect(ProposedOffer.roadmapSoon, ['Direct messages', 'Events']);

      final json = ProposedOffer.toJson();
      expect(json['monthlyPriceUsd'], 49);
      expect(json['priceLabel'], r'$49/mo');
      expect(json['isProposed'], isTrue);
      expect(json['headline'], ProposedOffer.headline);
      expect(json['disclaimer'], ProposedOffer.disclaimer);
      expect(json['comingSoonSnackbar'], ProposedOffer.comingSoonSnackbar);
      expect(json['roadmapNow'], ['Spaces', 'Feed']);
      expect(json['roadmapSoon'], ['Direct messages', 'Events']);
    });
  });
}
