import 'dart:io';

import 'package:refuge_giphy/refuge_giphy.dart';

/// Demonstrates paginated GIF search, stickers, and animated text with `refuge_giphy`.
///
/// Run with a runtime API key (never commit keys):
/// `GIPHY_API_KEY=... dart run example/main.dart`
Future<void> main() async {
  final apiKey = Platform.environment['GIPHY_API_KEY']?.trim() ?? '';
  if (apiKey.isEmpty) {
    stdout.writeln('Set GIPHY_API_KEY in the environment to run this example.');
    return;
  }

  final client = GiphyClient(apiKey: apiKey, ceiling: .pg, limit: 6);
  try {
    final gifs = await client.searchPage('calm ocean');
    stdout.writeln('Found ${gifs.items.length} GIFs (hasMore: ${gifs.hasMore}).');

    final stickers = await client.searchStickers('starlight');
    stdout.writeln('Found ${stickers.items.length} stickers.');

    final memes = await client.animateTextMemes('You belong here');
    stdout.writeln('Generated ${memes.length} animated text memes.');
  } finally {
    client.close();
  }
}
