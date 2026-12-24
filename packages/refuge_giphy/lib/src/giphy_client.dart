import 'dart:convert';

import 'package:http/http.dart' as http;

/// Highest content rating this client will ever surface.
enum GiphyRating {
  /// General audiences only.
  g('g', 0),

  /// Parental guidance; the default and strictest-allowed-by-product ceiling.
  pg('pg', 1);

  /// Creates a rating with its API [wire] value and strictness [_rank].
  const GiphyRating(this.wire, this._rank);

  /// Value sent as the `rating` query parameter.
  final String wire;
  final int _rank;

  /// Whether a server-reported [rating] is at or below this ceiling.
  /// Unknown or stricter-than-PG-unsafe values (pg-13, r) are never allowed.
  bool allows(String? rating) => switch (rating?.toLowerCase()) {
    'g' => true,
    'pg' => _rank >= GiphyRating.pg._rank,
    _ => false,
  };
}

/// A GIF with a still preview and an animated rendition.
final class GiphyGif {
  /// Creates a GIF result.
  const GiphyGif({
    required this.id,
    required this.title,
    required this.stillUrl,
    required this.animatedUrl,
  });

  /// GIPHY identifier.
  final String id;

  /// Human title, possibly empty.
  final String title;

  /// Static preview; show this until the member taps to play.
  final String stillUrl;

  /// Animated rendition for tap-to-play.
  final String animatedUrl;
}

/// Thrown for non-200 GIPHY responses.
final class GiphyException implements Exception {
  /// Creates an exception for [statusCode].
  const GiphyException(this.statusCode);

  /// HTTP status returned by GIPHY.
  final int statusCode;

  @override
  String toString() => 'GiphyException(status $statusCode)';
}

/// Pure-Dart GIPHY client. [apiKey] is supplied at runtime, never committed.
final class GiphyClient {
  /// Creates a client; inject [httpClient] for tests.
  GiphyClient({
    required this.apiKey,
    this.ceiling = .pg,
    http.Client? httpClient,
    this.host = 'api.giphy.com',
    this.limit = 12,
  }) : _http = httpClient ?? http.Client();

  /// Runtime API key; never commit this.
  final String apiKey;

  /// Highest rating allowed; results above it are dropped.
  final GiphyRating ceiling;

  /// API host.
  final String host;

  /// Results per request.
  final int limit;
  final http.Client _http;
  int _latest = 0;

  /// Searches GIFs for [query].
  Future<List<GiphyGif>> search(String query) => _fetch('/v1/gifs/search', {'q': query});

  /// Fetches trending GIFs.
  Future<List<GiphyGif>> trending() => _fetch('/v1/gifs/trending', {});

  /// Animates a custom [phrase] via the text API.
  ///
  /// GIPHY's `/v1/text/animate` endpoint does not guarantee `fixed_width_still`
  /// or `downsized_still`, so [GiphyGif.stillUrl] falls back to the animated
  /// URL when no still rendition is returned.
  Future<List<GiphyGif>> animateText(String phrase) =>
      _fetch('/v1/text/animate', {'m': phrase}, allowAnimatedStillFallback: true);

  /// Like [search], but resolves to null when a newer call has started, so
  /// a slow older query can never overwrite newer results.
  Future<List<GiphyGif>?> searchLatest(String query) async {
    final ticket = ++_latest;
    final result = await search(query);
    return ticket == _latest ? result : null;
  }

  Future<List<GiphyGif>> _fetch(
    String path,
    Map<String, String> extra, {
    bool allowAnimatedStillFallback = false,
  }) async {
    final uri = Uri.https(host, path, {
      'api_key': apiKey,
      'rating': ceiling.wire,
      'limit': '$limit',
      ...extra,
    });
    final response = await _http.get(uri);
    if (response.statusCode != 200) {
      throw GiphyException(response.statusCode);
    }
    final data = (jsonDecode(response.body) as Map<String, dynamic>)['data'];
    return [
      for (final item in data as List<dynamic>)
        if (item is Map<String, dynamic> && ceiling.allows(item['rating'] as String?))
          ?_toGif(item, allowAnimatedStillFallback: allowAnimatedStillFallback),
    ];
  }

  GiphyGif? _toGif(
    Map<String, dynamic> item, {
    bool allowAnimatedStillFallback = false,
  }) {
    final images = item['images'] as Map<String, dynamic>?;
    final still =
        (images?['fixed_width_still'] ?? images?['downsized_still']) as Map<String, dynamic>?;
    final anim = (images?['fixed_width'] ?? images?['downsized']) as Map<String, dynamic>?;
    final animUrl = anim?['url'] as String?;
    final stillUrl =
        (still?['url'] as String?) ?? (allowAnimatedStillFallback ? animUrl : null);
    if (stillUrl == null || animUrl == null) return null;
    return GiphyGif(
      id: item['id'] as String,
      title: (item['title'] as String?) ?? '',
      stillUrl: stillUrl,
      animatedUrl: animUrl,
    );
  }
}
