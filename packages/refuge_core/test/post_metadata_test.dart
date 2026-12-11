import 'dart:convert';
import 'dart:io';

import 'package:refuge_core/refuge_core.dart';
import 'package:test/test.dart';

File _coreFile(String relativePath) {
  final fromRoot = File('packages/refuge_core/$relativePath');
  if (fromRoot.existsSync()) return fromRoot;
  return File(relativePath);
}

void main() {
  group('PostMetadata & DemoPost optional extension (#80)', () {
    test('neutral maker fixture omits kind and metadata cleanly', () {
      final raw =
          jsonDecode(_coreFile('test/fixtures/neutral_maker_post.json').readAsStringSync())
              as Map<String, dynamic>;
      final post = DemoPost.fromJson(raw);

      expect(post.id, 'maker-post-1');
      expect(post.kind, isNull);
      expect(post.metadata, isNull);
      final encoded = post.toJson();
      expect(encoded.containsKey('kind'), isFalse);
      expect(encoded.containsKey('metadata'), isFalse);
    });

    test('session fixture parses mux_playback_id, scripture_refs, and unknown keys', () {
      final raw =
          jsonDecode(
                _coreFile('test/fixtures/session_with_media_metadata_post.json').readAsStringSync(),
              )
              as Map<String, dynamic>;
      final post = DemoPost.fromJson(raw);

      expect(post.kind, 'session');
      expect(post.metadata, isNotNull);
      expect(post.metadata!.muxPlaybackId, 'demo-playback-opaque-01');
      expect(post.metadata!.scriptureRefs, ['Genesis 1:1-2:3', 'Psalm 8']);
      expect(post.metadata!.extra['session_order'], 1);

      final roundTripped = DemoPost.fromJson(post.toJson());
      expect(roundTripped.kind, 'session');
      expect(roundTripped.metadata?.muxPlaybackId, 'demo-playback-opaque-01');
      expect(roundTripped.metadata?.scriptureRefs, ['Genesis 1:1-2:3', 'Psalm 8']);
      expect(roundTripped.metadata?.extra['session_order'], 1);
    });

    test('normalizes blank values, supports camelCase fallback, and drops empty metadata', () {
      expect(PostMetadata.tryParse(null), isNull);
      expect(PostMetadata.tryParse('invalid'), isNull);
      expect(
        PostMetadata.tryParse({
          'mux_playback_id': '   ',
          'scripture_refs': ['', '  '],
        }),
        isNull,
      );

      final camel = PostMetadata.fromJson(const {
        'muxPlaybackId': '  pb-42  ',
        'scriptureRefs': [' Romans 8:1 ', '', 'John 1:1-5'],
        'customFlag': true,
      });
      expect(camel.muxPlaybackId, 'pb-42');
      expect(camel.scriptureRefs, ['Romans 8:1', 'John 1:1-5']);
      expect(camel.toJson(), {
        'customFlag': true,
        'mux_playback_id': 'pb-42',
        'scripture_refs': ['Romans 8:1', 'John 1:1-5'],
      });
    });

    test('post_metadata.schema.json parses and keeps media metadata optional on posts only', () {
      final schema =
          jsonDecode(_coreFile('schema/post_metadata.schema.json').readAsStringSync())
              as Map<String, dynamic>;
      final required = (schema['required'] as List<dynamic>).cast<String>();
      expect(required, isNot(contains('kind')));
      expect(required, isNot(contains('metadata')));

      final properties = schema['properties'] as Map<String, dynamic>;
      final metadata = properties['metadata'] as Map<String, dynamic>;
      expect(metadata['additionalProperties'], isTrue);
      final metaProps = metadata['properties'] as Map<String, dynamic>;
      expect(metaProps.containsKey('mux_playback_id'), isTrue);
      expect(metaProps.containsKey('scripture_refs'), isTrue);
    });

    test('refuge_core has zero Mux SDK dependency', () {
      final pubspec = _coreFile('pubspec.yaml').readAsStringSync().toLowerCase();
      expect(pubspec, isNot(contains('mux')));
    });
  });
}
