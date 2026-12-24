/// Private hosted-playback adapter. Vendor hosts stay in this file.
abstract final class HostedPlaybackAdapter {
  static const _playbackHost = 'stream.mux.com';
  static const _thumbnailHost = 'image.mux.com';

  /// HLS playback [Uri] for a sanitized [playbackId] on [playbackHost].
  static Uri playbackUri({required String playbackId, String? playbackHost}) =>
      .https(playbackHost ?? _playbackHost, '/$playbackId.m3u8');

  /// Still thumbnail [Uri] for a sanitized [playbackId] on [thumbnailHost].
  static Uri thumbnailUri({required String playbackId, String? thumbnailHost}) =>
      .https(thumbnailHost ?? _thumbnailHost, '/$playbackId/thumbnail.jpg');
}
