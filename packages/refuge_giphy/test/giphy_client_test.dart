import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:refuge_giphy/refuge_giphy.dart';
import 'package:test/test.dart';

Map<String, dynamic> _gif(
  String id,
  String rating, {
  String? width,
  String? height,
  String? altText,
}) => {
  'id': id,
  'title': 't$id',
  'rating': rating,
  'alt_text': ?altText,
  'images': {
    'fixed_width': {'url': 'https://m/$id/anim.gif', 'width': ?width, 'height': ?height},
    'fixed_width_still': {'url': 'https://m/$id/still.gif'},
  },
};

http.Response _ok(List<Map<String, dynamic>> data, {Map<String, dynamic>? pagination}) =>
    .new(jsonEncode({'data': data, 'pagination': ?pagination}), 200);

final class _SpyHttpClient extends http.BaseClient {
  var closed = false;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async => throw UnimplementedError();

  @override
  void close() {
    closed = true;
    super.close();
  }
}

void main() {
  test('search sends key, query, clamps rating to pg, and parses dimensions & altText', () async {
    late Uri seen;
    final client = GiphyClient(
      apiKey: 'k',
      httpClient: MockClient((r) async {
        seen = r.url;
        return _ok([_gif('a', 'g', width: '200', height: '150', altText: 'Calm waving cat')]);
      }),
    );
    final gifs = await client.search('cats');
    expect(seen.path, '/v1/gifs/search');
    expect(seen.queryParameters['api_key'], 'k');
    expect(seen.queryParameters['q'], 'cats');
    expect(seen.queryParameters['rating'], 'pg');
    expect(gifs.single.stillUrl, 'https://m/a/still.gif');
    expect(gifs.single.animatedUrl, 'https://m/a/anim.gif');
    expect(gifs.single.width, 200);
    expect(gifs.single.height, 150);
    expect(gifs.single.altText, 'Calm waving cat');
    expect(gifs.single.accessibleLabel, 'Calm waving cat');
  });

  test(
    'searchPage and trendingPage expose pagination metadata and reject negative offset',
    () async {
      final seenUris = <Uri>[];
      final client = GiphyClient(
        apiKey: 'k',
        httpClient: MockClient((r) async {
          seenUris.add(r.url);
          return _ok(
            [_gif('a', 'g'), _gif('b', 'pg-13')],
            pagination: {'total_count': 25, 'count': 12, 'offset': 12},
          );
        }),
      );

      final searchPage = await client.searchPage('peace', offset: 12);
      expect(seenUris[0].path, '/v1/gifs/search');
      expect(seenUris[0].queryParameters['offset'], '12');
      expect(searchPage.items.map((g) => g.id), ['a']);
      expect(searchPage.totalCount, 25);
      expect(searchPage.count, 12);
      expect(searchPage.offset, 12);
      expect(searchPage.nextOffset, 24);
      expect(searchPage.hasMore, isTrue);

      final trendingPage = await client.trendingPage(offset: 24);
      expect(seenUris[1].path, '/v1/gifs/trending');
      expect(seenUris[1].queryParameters['offset'], '24');
      expect(trendingPage.items.map((g) => g.id), ['a']);

      await expectLater(() => client.searchPage('peace', offset: -1), throwsRangeError);
      expect(() => client.trendingPage(offset: -1), throwsRangeError);
    },
  );

  test(
    'throws GiphyException on malformed pagination and handles absent total_count (#207)',
    () async {
      final malformed = GiphyClient(
        apiKey: 'k',
        httpClient: MockClient((_) async => .new(jsonEncode({'data': [], 'pagination': []}), 200)),
      );
      await expectLater(malformed.searchPage('cats'), throwsA(isA<GiphyException>()));
      await expectLater(malformed.search('cats'), throwsA(isA<GiphyException>()));

      final omittedTotalFullPage = GiphyClient(
        apiKey: 'k',
        limit: 2,
        httpClient: MockClient(
          (_) async => _ok([_gif('a', 'g'), _gif('b', 'g')], pagination: {'count': 2, 'offset': 0}),
        ),
      );
      final fullPage = await omittedTotalFullPage.searchPage('cats');
      expect(fullPage.totalCount, isNull);
      expect(fullPage.hasMore, isTrue);

      final omittedTotalLastPage = GiphyClient(
        apiKey: 'k',
        limit: 2,
        httpClient: MockClient(
          (_) async => _ok([_gif('a', 'g')], pagination: {'count': 1, 'offset': 2}),
        ),
      );
      final lastPage = await omittedTotalLastPage.searchPage('cats', offset: 2);
      expect(lastPage.totalCount, isNull);
      expect(lastPage.hasMore, isFalse);
    },
  );

  test('searchStickers and trendingStickers query sticker endpoints with PG ceiling', () async {
    final seenUris = <Uri>[];
    final client = GiphyClient(
      apiKey: 'k',
      ceiling: .g,
      httpClient: MockClient((r) async {
        seenUris.add(r.url);
        return _ok(
          [_gif('s1', 'g'), _gif('s2', 'pg')],
          pagination: {'total_count': 2, 'count': 2, 'offset': 0},
        );
      }),
    );

    final search = await client.searchStickers('starlight', offset: 6);
    expect(seenUris[0].path, '/v1/stickers/search');
    expect(seenUris[0].queryParameters['q'], 'starlight');
    expect(seenUris[0].queryParameters['rating'], 'g');
    expect(seenUris[0].queryParameters['offset'], '6');
    expect(search.items.map((g) => g.id), ['s1']);
    expect(search.hasMore, isFalse);

    final trending = await client.trendingStickers();
    expect(seenUris[1].path, '/v1/stickers/trending');
    expect(seenUris[1].queryParameters.containsKey('offset'), isFalse);
    expect(trending.items.map((g) => g.id), ['s1']);

    expect((await client.searchStickers('   ')).items, isEmpty);
  });

  test('getById encodes id, enforces rating ceiling, and returns null on 404 or blank', () async {
    final seenUris = <Uri>[];
    final client = GiphyClient(
      apiKey: 'k',
      ceiling: .pg,
      httpClient: MockClient((r) async {
        seenUris.add(r.url);
        if (r.url.path.endsWith('/missing')) return .new('not found', 404);
        if (r.url.path.endsWith('/restricted')) {
          return .new(jsonEncode({'data': _gif('restricted', 'pg-13')}), 200);
        }
        return .new(jsonEncode({'data': _gif('ok1', 'pg')}), 200);
      }),
    );

    expect(await client.getById('   '), isNull);
    expect(seenUris, isEmpty);

    final found = await client.getById('ok1');
    expect(found?.id, 'ok1');
    expect(found?.accessibleLabel, 'tok1');
    expect(seenUris.last.path, '/v1/gifs/ok1');

    expect(await client.getById('missing'), isNull);
    expect(await client.getById('restricted'), isNull);
  });

  test('g ceiling is sent and drops pg results', () async {
    late Uri seen;
    final client = GiphyClient(
      apiKey: 'k',
      ceiling: .g,
      httpClient: MockClient((r) async {
        seen = r.url;
        return _ok([_gif('a', 'g'), _gif('b', 'pg')]);
      }),
    );
    final gifs = await client.trending();
    expect(seen.path, '/v1/gifs/trending');
    expect(seen.queryParameters['rating'], 'g');
    expect(gifs.map((g) => g.id), ['a']);
  });

  test('drops pg-13 and r results even if the server returns them', () async {
    final client = GiphyClient(
      apiKey: 'k',
      httpClient: MockClient(
        (_) async => _ok([_gif('a', 'pg'), _gif('b', 'pg-13'), _gif('c', 'r')]),
      ),
    );
    expect((await client.search('x')).map((g) => g.id), ['a']);
  });

  test('animateText maps phrase to m param and handles missing still rendition', () async {
    late Uri seen;
    final client = GiphyClient(
      apiKey: 'k',
      httpClient: MockClient((r) async {
        seen = r.url;
        return _ok([
          {
            'id': 't',
            'title': 'You are loved',
            'rating': 'g',
            'images': {
              'fixed_width': {'url': 'https://m/t/anim.gif'},
            },
          },
        ]);
      }),
    );
    final gifs = await client.animateText('You are loved');
    expect(seen.path, '/v1/text/animate');
    expect(seen.queryParameters['m'], 'You are loved');
    expect(gifs, hasLength(1));
    expect(gifs.single.animatedUrl, 'https://m/t/anim.gif');
    expect(gifs.single.stillUrl, 'https://m/t/anim.gif');
  });

  test('animateTextMemes encodes special phrases and enforces static-only stillUrl', () async {
    late Uri seen;
    final client = GiphyClient(
      apiKey: 'k',
      httpClient: MockClient((r) async {
        seen = r.url;
        return _ok([
          {
            'id': 'm1',
            'title': 'Peace & Joy!',
            'rating': 'pg',
            'images': {
              'fixed_width': {'url': 'https://m/m1/anim.gif'},
            },
          },
          _gif('m2', 'g'),
        ]);
      }),
    );
    final memes = await client.animateTextMemes('  Peace & Joy!  ');
    expect(seen.queryParameters['m'], 'Peace & Joy!');
    expect(seen.queryParameters['rating'], 'pg');
    expect(seen.toString(), contains('Peace+%26+Joy%21'));
    expect(memes, hasLength(2));

    expect(memes[0].kind, CalmMemeKind.animatedText);
    expect(memes[0].kind.wire, 'animated text');
    expect(memes[0].stillUrl, isNull);
    expect(memes[0].hasStaticPreview, isFalse);
    expect(memes[0].animatedUrl, 'https://m/m1/anim.gif');

    expect(memes[1].stillUrl, 'https://m/m2/still.gif');
    expect(memes[1].hasStaticPreview, isTrue);
    expect(memes[1].animatedUrl, 'https://m/m2/anim.gif');
  });

  test('empty or whitespace input returns empty without issuing network requests', () async {
    var calls = 0;
    final client = GiphyClient(
      apiKey: 'k',
      httpClient: MockClient((_) async {
        calls++;
        return _ok([]);
      }),
    );
    expect(await client.animateText('   '), isEmpty);
    expect(await client.animateTextMemes(''), isEmpty);
    expect(await client.search('  \t '), isEmpty);
    expect(await client.searchMemes(''), isEmpty);
    expect((await client.searchPage('   ')).items, isEmpty);
    expect(calls, 0);
  });

  test('non-200 throws GiphyException with calm fallback message on 429', () async {
    final client = GiphyClient(apiKey: 'k', httpClient: MockClient((_) async => .new('no', 429)));
    await expectLater(
      client.search('x'),
      throwsA(
        isA<GiphyException>()
            .having((e) => e.statusCode, 'statusCode', 429)
            .having((e) => e.isRateLimited, 'isRateLimited', isTrue)
            .having((e) => e.message, 'message', GiphyException.rateLimitMessage),
      ),
    );
  });

  test('malformed JSON throws GiphyException and skips items without valid id', () async {
    final badJson = GiphyClient(
      apiKey: 'k',
      httpClient: MockClient((_) async => .new('{not-json', 200)),
    );
    await expectLater(badJson.search('x'), throwsA(isA<GiphyException>()));

    final partial = GiphyClient(
      apiKey: 'k',
      httpClient: MockClient(
        (_) async => _ok([
          {
            'rating': 'g',
            'images': {
              'fixed_width': {'url': 'https://m/bad/anim.gif'},
              'fixed_width_still': {'url': 'https://m/bad/still.gif'},
            },
          },
          _gif('ok', 'g'),
        ]),
      ),
    );
    expect((await partial.search('x')).map((g) => g.id), ['ok']);
  });

  test('searchLatest returns null for a superseded slow query', () async {
    final slow = Completer<http.Response>();
    final client = GiphyClient(
      apiKey: 'k',
      httpClient: MockClient((r) async {
        if (r.url.queryParameters['q'] == 'old') return slow.future;
        return _ok([_gif('new', 'g')]);
      }),
    );
    final old = client.searchLatest('old');
    final fresh = await client.searchLatest('new');
    slow.complete(_ok([_gif('old', 'g')]));
    expect(await old, isNull);
    expect(fresh!.single.id, 'new');
  });

  test('searchLatest suppresses failures from superseded queries but rethrows current', () async {
    final slow = Completer<http.Response>();
    final client = GiphyClient(
      apiKey: 'k',
      httpClient: MockClient((r) async {
        if (r.url.queryParameters['q'] == 'old') return slow.future;
        if (r.url.queryParameters['q'] == 'fail') return .new('rate limit', 429);
        return _ok([_gif('new', 'g')]);
      }),
    );
    final old = client.searchLatest('old');
    final fresh = await client.searchLatest('new');
    slow.complete(.new('rate limit', 429));
    expect(await old, isNull);
    expect(fresh!.single.id, 'new');

    await expectLater(client.searchLatest('fail'), throwsA(isA<GiphyException>()));
  });

  test('animateTextLatest suppresses superseded slow phrase responses', () async {
    final slow = Completer<http.Response>();
    final client = GiphyClient(
      apiKey: 'k',
      httpClient: MockClient((r) async {
        if (r.url.queryParameters['m'] == 'old') return slow.future;
        return _ok([_gif('fresh', 'g')]);
      }),
    );
    final old = client.animateTextLatest('old');
    final fresh = await client.animateTextLatest('new');
    slow.complete(_ok([_gif('old', 'g')]));
    expect(await old, isNull);
    expect(fresh!.single.kind, CalmMemeKind.animatedText);
    expect(fresh.single.id, 'fresh');
  });

  test('close releases internally created client without closing injected client', () {
    final spy = _SpyHttpClient();
    GiphyClient(apiKey: 'k', httpClient: spy).close();
    expect(spy.closed, isFalse);

    final owned = GiphyClient(apiKey: 'k');
    expect(owned.close, returnsNormally);
  });
}
