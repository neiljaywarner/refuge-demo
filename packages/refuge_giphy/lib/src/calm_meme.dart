import 'giphy_client.dart';

/// Media category for a [CalmMeme] entry (`#162`).
enum CalmMemeKind {
  /// Standard GIF attachment.
  gif('gif'),

  /// Custom phrase generated via GIPHY Animated Text.
  animatedText('animated text');

  /// Creates a kind with its [wire] string.
  const CalmMemeKind(this.wire);

  /// Stable human/wire representation (`'gif'` or `'animated text'`).
  final String wire;
}

/// Calm, sensory-safe meme/GIF domain model carrying still and animated URLs (`#162`).
final class CalmMeme {
  /// Creates a [CalmMeme].
  const CalmMeme({
    required this.id,
    required this.title,
    required this.stillUrl,
    required this.animatedUrl,
    required this.kind,
  });

  /// Maps a [GiphyGif] into a [CalmMeme] tagged with [kind].
  factory CalmMeme.fromGiphyGif(GiphyGif gif, {required CalmMemeKind kind}) => .new(
    id: gif.id,
    title: gif.title,
    stillUrl: gif.stillUrl,
    animatedUrl: gif.animatedUrl,
    kind: kind,
  );

  /// Stable media identifier.
  final String id;

  /// Accessible caption or phrase text.
  final String title;

  /// Static preview URL shown until the member taps to animate.
  final String stillUrl;

  /// Animated rendition URL shown only on explicit tap.
  final String animatedUrl;

  /// Whether this entry is a standard GIF or animated text.
  final CalmMemeKind kind;
}
