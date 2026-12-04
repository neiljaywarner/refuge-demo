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
      final snapshot = fallbackSnapshot(DemoFlavor.demo);
      final spaceNames = snapshot.posts.map((p) => p.spaceName).toSet();
      expect(spaceNames.length, greaterThanOrEqualTo(2));
      expect(spaceNames, containsAll(['Show & Tell', 'Workshop Notes']));
      expect(snapshot.personas.length, greaterThanOrEqualTo(3));
      final names = snapshot.personas.map((p) => p.displayName).toSet();
      expect(names, containsAll(['Maya Chen', 'Alex Rivera', 'Priya Nair']));
      final priya = snapshot.personas.firstWhere(
        (p) => p.displayName == 'Priya Nair',
      );
      expect(priya.id, 'demo-p3');
      expect(priya.handle, '@priya_makes');
    });

    test('prependPost adds new post at index 0 immutably', () {
      final base = fallbackSnapshot(DemoFlavor.demo);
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
      expect(
        missingFields.createdAt,
        DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      );
    });
  });

  group('RefugeDemoApiClient', () {
    test('parses live snapshot response cleanly', () async {
      final client = RefugeDemoApiClient(
        baseUrl: 'https://demo.refugesite.com/',
        flavor: DemoFlavor.demo,
        httpClient: MockClient((request) async {
          expect(
            request.url.toString(),
            'https://demo.refugesite.com/api/v1/snapshot',
          );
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
        flavor: DemoFlavor.bemademo,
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
        flavor: DemoFlavor.demo,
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
        final baseline = File('${tmpDir.path}/baseline')
          ..writeAsStringSync('85.0\n');
        final lcovPass = File('${tmpDir.path}/pass.info')
          ..writeAsStringSync(
            'SF:lib/src/models.dart\nLF:10\nLH:9\nend_of_record\n'
            'SF:lib/main.dart\nLF:20\nLH:0\nend_of_record\n',
          );
        final lcovFail = File('${tmpDir.path}/fail.info')
          ..writeAsStringSync(
            'SF:lib/src/models.dart\nLF:10\nLH:7\nend_of_record\n',
          );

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
}
