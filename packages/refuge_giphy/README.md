# refuge_giphy

Calm, sensory-safe, PG-capped pure-Dart GIPHY client for Refuge apps and demos.

- **Hard rating ceiling (`g` or `pg`):** Sent in every request *and* re-verified client-side so `pg-13` and `r` items are always dropped even if upstream mislabels a page.
- **Static-first previews:** Every `GiphyGif` exposes `stillUrl` alongside `animatedUrl`, and `CalmMeme.fromGiphyGif` sets `stillUrl` to `null` when GIPHY omits a genuine static rendition so UIs never auto-animate.
- **Full endpoint coverage:** GIF search & trending (`search`, `searchPage`, `trending`, `trendingPage`), transparent stickers (`searchStickers`, `trendingStickers`), single-ID lookup (`getById`), animated text (`animateText`, `animateTextMemes`), and race-safe latest-only helpers (`searchLatest`, `animateTextLatest`).
- **Accessible metadata:** Optional `width`, `height`, `altText`, and `accessibleLabel` on `GiphyGif` for aspect-ratio layout stability and screen readers.
- **Calm errors:** `GiphyException.isRateLimited` maps HTTP `429` to `GiphyException.rateLimitMessage` without leaking API keys or stack details.

## Quick Start

```dart
import 'dart:io';

import 'package:refuge_giphy/refuge_giphy.dart';

Future<void> main() async {
  final apiKey = Platform.environment['GIPHY_API_KEY'] ?? '';
  if (apiKey.isEmpty) return;

  final client = GiphyClient(apiKey: apiKey, ceiling: .pg, limit: 12);
  try {
    final page = await client.searchPage('peaceful waves', offset: 0);
    for (final gif in page.items) {
      stdout.writeln('${gif.id}: ${gif.accessibleLabel} (${gif.stillUrl})');
    }
    if (page.hasMore) {
      final next = await client.searchPage('peaceful waves', offset: page.nextOffset);
      stdout.writeln('Loaded ${next.items.length} more GIFs.');
    }
  } finally {
    client.close();
  }
}
```

## Security & Privacy

- Supply `apiKey` at runtime (never commit API keys to source control).
- Always call `client.close()` when letting `GiphyClient` manage its own `http.Client`.

Part of #152.
