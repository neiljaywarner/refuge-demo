import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:refuge_giphy/refuge_giphy.dart';
import 'package:test/test.dart';

Map<String, dynamic> _gif(String id, String rating) => {
  'id': id,
  'title': 't$id',
  'rating': rating,
  'images': {
    'fixed_width': {'url': 'https://m/$id/anim.gif'},
    'fixed_width_still': {'url': 'https://m/$id/still.gif'},
  },
};

http.Response _ok(List<Map<String, dynamic>> data) =>
    http.Response(jsonEncode({'data': data}), 200);

void main() {
  test('search sends key, query, and clamps rating to pg', () async {
    late Uri seen;
    final client = GiphyClient(
      apiKey: 'k',
      httpClient: MockClient((r) async {
        seen = r.url;
        return _ok([_gif('a', 'g')]);
      }),
    );
    final gifs = await client.search('cats');
    expect(seen.path, '/v1/gifs/search');
    expect(seen.queryParameters['api_key'], 'k');
    expect(seen.queryParameters['q'], 'cats');
    expect(seen.queryParameters['rating'], 'pg');
    expect(gifs.single.stillUrl, 'https://m/a/still.gif');
    expect(gifs.single.animatedUrl, 'https://m/a/anim.gif');
  });

  test('g ceiling is sent and drops pg results', () async {
    late Uri seen;
    final client = GiphyClient(
      apiKey: 'k',
      ceiling: GiphyRating.g,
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

  test('non-200 throws GiphyException', () {
    final client = GiphyClient(
      apiKey: 'k',
      httpClient: MockClient((_) async => http.Response('no', 429)),
    );
    expect(client.search('x'), throwsA(isA<GiphyException>()));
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
}
