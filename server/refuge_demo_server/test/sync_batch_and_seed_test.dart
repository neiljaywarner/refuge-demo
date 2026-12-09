import 'dart:convert';

import 'package:refuge_demo_server/sync_batch.dart';
import 'package:test/test.dart';

void main() {
  test('tenantSeedForFlavor isolates demo and bemademo seeds cleanly', () {
    final demoSeed = tenantSeedForFlavor('demo');
    final bemaSeed = tenantSeedForFlavor('bemademo');

    expect(demoSeed.displayName, isNot(bemaSeed.displayName));
    expect(demoSeed.personaId, isNot(bemaSeed.personaId));
    expect(demoSeed.handle, isNot(bemaSeed.handle));
    expect(demoSeed.spaceName, 'Show & Tell');
    expect(bemaSeed.spaceName, 'Weekly Discussion');

    final bemaJson = jsonEncode({
      'displayName': bemaSeed.displayName,
      'bio': bemaSeed.bio,
      'spaceName': bemaSeed.spaceName,
      'postTitle': bemaSeed.postTitle,
      'postBody': bemaSeed.postBody,
      'callTitle': bemaSeed.callTitle,
      'callHost': bemaSeed.callHost,
    }).toLowerCase();

    expect(bemaJson, isNot(contains('northstar')));
    expect(bemaJson, isNot(contains('maker collective')));
    expect(bemaJson, isNot(contains('show & tell')));
  });

  test('parseSyncBatch parses PUT, PATCH, and DELETE entries', () {
    final entries = parseSyncBatch({
      'crud': [
        {
          'op': 'PUT',
          'table': 'demo_posts',
          'id': 'iso-post-1',
          'opData': {
            'spaceName': 'Workshop',
            'title': 'Offline note',
            'body': 'Synced via batch upload',
          },
        },
        {
          'op': 'PATCH',
          'table': 'demo_posts',
          'id': 'iso-post-1',
          'opData': {'body': 'Updated note'},
        },
        {'op': 'DELETE', 'table': 'demo_posts', 'id': 'iso-post-2'},
      ],
    });

    expect(entries, hasLength(3));
    expect(entries[0].op, SyncCrudOp.put);
    expect(entries[0].table, 'demo_posts');
    expect(entries[0].id, 'iso-post-1');
    expect(entries[0].spaceName, 'Workshop');
    expect(entries[1].op, SyncCrudOp.patch);
    expect(entries[1].body, 'Updated note');
    expect(entries[2].op, SyncCrudOp.delete);
    expect(entries[2].id, 'iso-post-2');
  });

  test('parseSyncBatch supports snake_case opData keys', () {
    final entries = parseSyncBatch({
      'crud': [
        {
          'op': 'PUT',
          'table': 'demo_posts',
          'id': 'snake_1',
          'opData': {
            'author_id': 'demo-persona-1',
            'space_name': 'General',
            'title': 'Title',
            'body': 'Body',
          },
        },
      ],
    });

    expect(entries.single.authorId, 'demo-persona-1');
    expect(entries.single.spaceName, 'General');
  });

  test('parseSyncBatch rejects disallowed tables, bad ops, and invalid ids', () {
    expect(
      () => parseSyncBatch({'crud': <Object?>[]}),
      throwsA(isA<SyncBatchValidationException>().having((e) => e.code, 'code', 'invalid_batch')),
    );
    expect(
      () => parseSyncBatch({
        'crud': [
          {'op': 'PUT', 'table': 'demo_personas', 'id': 'p1', 'opData': <String, Object?>{}},
        ],
      }),
      throwsA(
        isA<SyncBatchValidationException>().having((e) => e.code, 'code', 'unsupported_table'),
      ),
    );
    expect(
      () => parseSyncBatch({
        'crud': [
          {'op': 'TRUNCATE', 'table': 'demo_posts', 'id': 'p1'},
        ],
      }),
      throwsA(isA<SyncBatchValidationException>().having((e) => e.code, 'code', 'invalid_op')),
    );
    expect(
      () => parseSyncBatch({
        'crud': [
          {'op': 'DELETE', 'table': 'demo_posts', 'id': 'bad id with spaces'},
        ],
      }),
      throwsA(isA<SyncBatchValidationException>().having((e) => e.code, 'code', 'invalid_id')),
    );
    expect(
      () => parseSyncBatch({
        'crud': [
          {'op': 'PATCH', 'table': 'demo_posts', 'id': 'ok-1', 'opData': <String, Object?>{}},
        ],
      }),
      throwsA(isA<SyncBatchValidationException>().having((e) => e.code, 'code', 'invalid_fields')),
    );
  });

  test(
    'applySyncBatchWithRunner inserts, replays idempotently, and updates author_id on PUT conflict',
    () async {
      final validAuthors = {'demo-persona-1', 'demo-persona-2'};
      final posts = <String, Map<String, Object?>>{};
      final executedSql = <String>[];

      Future<bool> runQuery(String sql, Map<String, Object?> params) async {
        executedSql.add(sql);
        if (sql.contains('FROM demo_personas')) {
          return validAuthors.contains(params['id']);
        }
        if (sql.contains('INSERT INTO demo_posts')) {
          posts[params['id']! as String] = {
            'author_id': params['authorId'],
            'space_name': params['spaceName'],
            'title': params['title'],
            'body': params['body'],
          };
          return true;
        }
        return false;
      }

      await applySyncBatchWithRunner(runQuery, 'demo', [
        const SyncBatchEntry(
          op: .put,
          table: 'demo_posts',
          id: 'post-put-1',
          spaceName: 'Show & Tell',
          title: 'First',
          body: 'Initial body',
          authorId: 'demo-persona-1',
        ),
      ]);
      await applySyncBatchWithRunner(runQuery, 'demo', [
        const SyncBatchEntry(
          op: .put,
          table: 'demo_posts',
          id: 'post-put-1',
          spaceName: 'Show & Tell',
          title: 'First',
          body: 'Initial body',
          authorId: 'demo-persona-1',
        ),
      ]);
      await applySyncBatchWithRunner(runQuery, 'demo', [
        const SyncBatchEntry(
          op: .put,
          table: 'demo_posts',
          id: 'post-put-1',
          spaceName: 'Show & Tell',
          title: 'Reattributed',
          body: 'Updated body',
          authorId: 'demo-persona-2',
        ),
      ]);

      expect(posts, hasLength(1));
      expect(posts['post-put-1']?['author_id'], 'demo-persona-2');
      expect(posts['post-put-1']?['title'], 'Reattributed');
      expect(executedSql.any((s) => s.contains('author_id = EXCLUDED.author_id')), isTrue);
    },
  );

  group('ServerFeatureConfig', () {
    test('defaults enable clubs/DMs/calls for demo and disable them for bemademo', () {
      final demo = ServerFeatureConfig.forFlavor('demo');
      expect(demo.clubs, isTrue);
      expect(demo.directMessagesEnabled, isTrue);
      expect(demo.syncTables, containsAll(['club_slots', 'club_signups', 'demo_direct_messages']));
      expect(demo.disabledFeatureForTable('club_slots'), isNull);

      final bema = ServerFeatureConfig.forFlavor('bemademo');
      expect(bema.clubs, isFalse);
      expect(bema.directMessagesEnabled, isFalse);
      expect(bema.calls, isFalse);
      expect(bema.courses, isTrue);
      expect(bema.syncTables, ['demo_posts', 'course_modules']);
      expect(bema.disabledFeatureForTable('club_slots'), 'clubs');
      expect(bema.disabledFeatureForTable('demo_direct_messages'), 'direct_messages');
      expect(bema.disabledFeatureForTable('demo_personas'), isNull);
    });

    test('TENANT_FEATURES flips HTTP and sync gates cleanly without code changes', () {
      final coursesOnly = ServerFeatureConfig.fromEnv('demo', 'courses');
      expect(coursesOnly.community, isFalse);
      expect(coursesOnly.directMessagesEnabled, isFalse);
      expect(coursesOnly.clubs, isFalse);
      expect(coursesOnly.courses, isTrue);
      expect(coursesOnly.syncTables, ['course_modules']);
      expect(
        coursesOnly.disabledFeatureInPayload({
          'crud': [
            {'op': 'PUT', 'table': 'demo_posts', 'id': 'p1', 'opData': <String, Object?>{}},
          ],
        }),
        'community',
      );
      expect(
        coursesOnly.disabledFeatureInPayload({
          'crud': [
            {'op': 'DELETE', 'table': 'demo_personas', 'id': 'p1'},
          ],
        }),
        isNull,
      );
    });
  });
}
