import 'dart:convert';

import 'package:http/http.dart' as http;

import 'calm_meme.dart';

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

/// A GIF or sticker with a still preview and an animated rendition.
final class GiphyGif {
  /// Creates a GIF or sticker result.
  const GiphyGif({
    required this.id,
    required this.title,
    required this.stillUrl,
    required this.animatedUrl,
    this.width,
    this.height,
    this.altText = '',
  });

  /// GIPHY identifier.
  final String id;

  /// Human title, possibly empty.
  final String title;

  /// Static preview; show this until the member taps to play.
  final String stillUrl;

  /// Animated rendition for tap-to-play.
  final String animatedUrl;

  /// Optional intrinsic pixel width of the selected rendition.
  final int? width;

  /// Optional intrinsic pixel height of the selected rendition.
  final int? height;

  /// Optional accessibility description from GIPHY's `alt_text` field.
  final String altText;

  /// Best available accessible label, preferring [altText] then [title].
  String get accessibleLabel => altText.trim().isNotEmpty ? altText.trim() : title.trim();
}

/// A paginated slice of [GiphyGif] entries returned by GIPHY search/trending.
final class GiphyPage {
  /// Creates a paginated GIPHY result page.
  const GiphyPage({
    required this.items,
    required this.totalCount,
    required this.count,
    required this.offset,
    this.pageLimit,
  });

  /// Empty result page returned for blank queries without network calls.
  static const empty = GiphyPage(items: [], totalCount: 0, count: 0, offset: 0);

  /// Filtered items at or below the client's [GiphyRating] ceiling.
  final List<GiphyGif> items;

  /// Total items GIPHY reports matching the query, or `null` when omitted.
  final int? totalCount;

  /// Raw page count returned by GIPHY before client-side rating filtering.
  final int count;

  /// Zero-based starting offset of this page.
  final int offset;

  /// Requested page size used to infer continuation when [totalCount] is `null`.
  final int? pageLimit;

  /// Offset to request for the following page.
  int get nextOffset => offset + count;

  /// Whether additional items are available beyond this page.
  ///
  /// Uses [totalCount] when supplied by GIPHY; otherwise treats a full raw page
  /// (`count >= pageLimit`) as having more pages available.
  bool get hasMore {
    if (count <= 0) return false;
    final total = totalCount;
    if (total != null) return nextOffset < total;
    final cap = pageLimit;
    return cap != null && count >= cap;
  }
}

/// Thrown for non-200 or malformed GIPHY responses.
final class GiphyException implements Exception {
  /// Creates an exception for [statusCode].
  const GiphyException(this.statusCode, [this.message]);

  /// Calm member-facing fallback message used when GIPHY returns HTTP 429.
  static const rateLimitMessage =
      'GIF search is taking a brief breather. Please try again in a moment.';

  /// HTTP status returned by GIPHY.
  final int statusCode;

  /// Optional diagnostic detail or calm fallback message (never includes secrets).
  final String? message;

  /// Whether this failure represents a GIPHY rate limit (`HTTP 429`).
  bool get isRateLimited => statusCode == 429;

  @override
  String toString() => message == null
      ? 'GiphyException(status $statusCode)'
      : 'GiphyException(status $statusCode: $message)';
}

/// Pure-Dart GIPHY client. [apiKey] is supplied at runtime, never committed.
final class GiphyClient {
  /// Creates a client; inject [httpClient] for tests.
  ///
  /// When [httpClient] is omitted, this client creates and owns an internal
  /// `http.Client` that callers should release via [close]. Injected clients
  /// remain caller-owned and are not closed by [close].
  GiphyClient({
    required this.apiKey,
    this.ceiling = .pg,
    http.Client? httpClient,
    this.host = 'api.giphy.com',
    this.limit = 12,
  }) : _http = httpClient ?? .new(),
       _ownsHttpClient = httpClient == null;

  /// Runtime API key; never commit this.
  final String apiKey;

  /// Highest rating allowed; results above it are dropped.
  final GiphyRating ceiling;

  /// API host.
  final String host;

  /// Results per request.
  final int limit;
  final http.Client _http;
  final bool _ownsHttpClient;
  int _latest = 0;

  /// Closes the internally created HTTP client, if any.
  ///
  /// Injected `httpClient` instances remain owned by the caller.
  void close() {
    if (_ownsHttpClient) _http.close();
  }

  /// Searches GIFs for [query]. Returns an empty list for blank queries.
  Future<List<GiphyGif>> search(String query) async => (await searchPage(query)).items;

  /// Searches GIFs for [query] starting at zero-based [offset].
  Future<GiphyPage> searchPage(String query, {int offset = 0}) async {
    RangeError.checkNotNegative(offset, 'offset');
    final trimmed = query.trim();
    if (trimmed.isEmpty) return .empty;
    return _fetchPage('/v1/gifs/search', {'q': trimmed, if (offset > 0) 'offset': '$offset'});
  }

  /// Searches GIFs and maps them to [CalmMeme] entries (`kind: CalmMemeKind.gif`).
  Future<List<CalmMeme>> searchMemes(String query) async => [
    for (final gif in await search(query)) .fromGiphyGif(gif, kind: .gif),
  ];

  /// Fetches trending GIFs.
  Future<List<GiphyGif>> trending() async => (await trendingPage()).items;

  /// Fetches trending GIFs starting at zero-based [offset].
  Future<GiphyPage> trendingPage({int offset = 0}) {
    RangeError.checkNotNegative(offset, 'offset');
    return _fetchPage('/v1/gifs/trending', {if (offset > 0) 'offset': '$offset'});
  }

  /// Searches transparent stickers for [query] starting at zero-based [offset].
  Future<GiphyPage> searchStickers(String query, {int offset = 0}) async {
    RangeError.checkNotNegative(offset, 'offset');
    final trimmed = query.trim();
    if (trimmed.isEmpty) return .empty;
    return _fetchPage('/v1/stickers/search', {'q': trimmed, if (offset > 0) 'offset': '$offset'});
  }

  /// Fetches trending transparent stickers starting at zero-based [offset].
  Future<GiphyPage> trendingStickers({int offset = 0}) {
    RangeError.checkNotNegative(offset, 'offset');
    return _fetchPage('/v1/stickers/trending', {if (offset > 0) 'offset': '$offset'});
  }

  /// Fetches a single GIF by [id], returning `null` if blank, missing (HTTP 404),
  /// or above this client's [ceiling].
  Future<GiphyGif?> getById(String id) async {
    final trimmed = id.trim();
    if (trimmed.isEmpty) return null;
    final uri = Uri.https(host, '/v1/gifs/${Uri.encodeComponent(trimmed)}', {
      'api_key': apiKey,
      'rating': ceiling.wire,
    });
    final response = await _http.get(uri);
    if (response.statusCode == 404) return null;
    if (response.statusCode != 200) {
      throw GiphyException(
        response.statusCode,
        response.statusCode == 429 ? GiphyException.rateLimitMessage : null,
      );
    }
    final decoded = _decodeObject(response.body);
    final data = decoded['data'];
    if (data is! Map<String, dynamic>) {
      throw const GiphyException(200, 'unexpected response shape');
    }
    if (!ceiling.allows(data['rating'] as String?)) return null;
    return _toGif(data);
  }

  /// Animates a custom [phrase] via the text API. Returns empty for blank input.
  ///
  /// GIPHY's `/v1/text/animate` endpoint does not guarantee `fixed_width_still`
  /// or `downsized_still`, so [GiphyGif.stillUrl] falls back to the animated
  /// URL when no still rendition is returned.
  Future<List<GiphyGif>> animateText(String phrase) async {
    final trimmed = phrase.trim();
    if (trimmed.isEmpty) return const [];
    return (await _fetchPage('/v1/text/animate', {
      'm': trimmed,
    }, allowAnimatedStillFallback: true)).items;
  }

  /// Animates a custom [phrase] and maps results to [CalmMeme] entries
  /// (`kind: CalmMemeKind.animatedText`).
  Future<List<CalmMeme>> animateTextMemes(String phrase) async => [
    for (final gif in await animateText(phrase)) .fromGiphyGif(gif, kind: .animatedText),
  ];

  /// Like [search], but resolves to null when a newer call has started, so
  /// a slow older query (whether it succeeds or fails) can never overwrite or
  /// disrupt newer results.
  Future<List<GiphyGif>?> searchLatest(String query) => _latestOnly(() => search(query));

  /// Like [animateTextMemes], but resolves to null when a newer call has
  /// started so stale responses or errors never overwrite newer animated text.
  Future<List<CalmMeme>?> animateTextLatest(String phrase) =>
      _latestOnly(() => animateTextMemes(phrase));

  Future<T?> _latestOnly<T>(Future<T> Function() run) async {
    final ticket = ++_latest;
    try {
      final result = await run();
      return ticket == _latest ? result : null;
    } catch (_) {
      if (ticket != _latest) return null;
      rethrow;
    }
  }

  Future<GiphyPage> _fetchPage(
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
      throw GiphyException(
        response.statusCode,
        response.statusCode == 429 ? GiphyException.rateLimitMessage : null,
      );
    }
    final decoded = _decodeObject(response.body);
    if (decoded['data'] is! List<dynamic>) {
      throw const GiphyException(200, 'unexpected response shape');
    }
    final data = decoded['data'] as List<dynamic>;
    final items = [
      for (final item in data)
        if (item is Map<String, dynamic> && ceiling.allows(item['rating'] as String?))
          ?_toGif(item, allowAnimatedStillFallback: allowAnimatedStillFallback),
    ];
    final rawPagination = decoded['pagination'];
    if (rawPagination != null && rawPagination is! Map<String, dynamic>) {
      throw const GiphyException(200, 'unexpected pagination shape');
    }
    final pagination = rawPagination as Map<String, dynamic>?;
    final count = _parseInt(pagination?['count']) ?? data.length;
    final offset = _parseInt(pagination?['offset']) ?? _parseInt(extra['offset']) ?? 0;
    final totalCount = _parseInt(pagination?['total_count']);
    return .new(
      items: items,
      totalCount: totalCount,
      count: count,
      offset: offset,
      pageLimit: limit,
    );
  }

  Map<String, dynamic> _decodeObject(String rawBody) {
    final Object? decoded;
    try {
      decoded = jsonDecode(rawBody);
    } on FormatException {
      throw const GiphyException(200, 'invalid JSON payload');
    }
    if (decoded is! Map<String, dynamic>) {
      throw const GiphyException(200, 'unexpected response shape');
    }
    return decoded;
  }

  GiphyGif? _toGif(Map<String, dynamic> item, {bool allowAnimatedStillFallback = false}) {
    final id = item['id'];
    if (id is! String || id.isEmpty) return null;
    final images = item['images'] as Map<String, dynamic>?;
    final still =
        (images?['fixed_width_still'] ?? images?['downsized_still']) as Map<String, dynamic>?;
    final anim = (images?['fixed_width'] ?? images?['downsized']) as Map<String, dynamic>?;
    final animUrl = anim?['url'] as String?;
    final stillUrl = (still?['url'] as String?) ?? (allowAnimatedStillFallback ? animUrl : null);
    if (stillUrl == null || animUrl == null) return null;
    return .new(
      id: id,
      title: (item['title'] as String?) ?? '',
      stillUrl: stillUrl,
      animatedUrl: animUrl,
      width: _parseInt(anim?['width']) ?? _parseInt(still?['width']),
      height: _parseInt(anim?['height']) ?? _parseInt(still?['height']),
      altText: (item['alt_text'] as String?) ?? '',
    );
  }

  int? _parseInt(Object? raw) => switch (raw) {
    final int value => value,
    final String text => int.tryParse(text.trim()),
    _ => null,
  };
}
