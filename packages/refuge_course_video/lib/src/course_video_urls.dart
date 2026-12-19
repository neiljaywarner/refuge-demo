/// Playback ids are URL path segments: letters and digits only.
final _playbackIdPattern = RegExp(r'^[A-Za-z0-9]{8,128}$');

/// Hostnames a tenant may supply for playback or thumbnails.
final _hostPattern = RegExp(
  r'^[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?(?:\.[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?)+$',
);

/// Tenant slugs are lowercase letters, digits, and hyphens.
final _tenantSlugPattern = RegExp(r'^[a-z0-9]+(?:-[a-z0-9]+)*$');

/// Returns a trimmed playback id, or `null` when [raw] is missing or unsafe.
String? sanitizeCourseVideoPlaybackId(String? raw) {
  if (raw == null) {
    return null;
  }
  final trimmed = raw.trim();
  if (trimmed.isEmpty || !_playbackIdPattern.hasMatch(trimmed)) {
    return null;
  }
  return trimmed;
}

/// Returns an HTTPS [Uri] for [raw], or `null` when the value is unsafe.
Uri? sanitizeCourseVideoUrl(String? raw) {
  if (raw == null) {
    return null;
  }
  final trimmed = raw.trim();
  if (trimmed.isEmpty) {
    return null;
  }
  final uri = Uri.tryParse(trimmed);
  if (uri == null || uri.scheme != 'https' || uri.host.isEmpty || uri.userInfo.isNotEmpty) {
    return null;
  }
  return uri;
}

/// Returns a hostname, or `null` when [raw] is missing or unsafe.
String? sanitizeCourseVideoHost(String? raw) {
  if (raw == null) {
    return null;
  }
  var trimmed = raw.trim().toLowerCase();
  if (trimmed.startsWith('https://')) {
    trimmed = trimmed.substring('https://'.length);
  }
  if (trimmed.endsWith('/')) {
    trimmed = trimmed.substring(0, trimmed.length - 1);
  }
  if (trimmed.isEmpty || trimmed.contains('/') || trimmed.contains(':')) {
    return null;
  }
  if (!_hostPattern.hasMatch(trimmed)) {
    return null;
  }
  return trimmed;
}

/// Returns a tenant slug, or `null` when [raw] is missing or unsafe.
String? sanitizeCourseVideoTenantSlug(String? raw) {
  if (raw == null) {
    return null;
  }
  final trimmed = raw.trim().toLowerCase();
  if (trimmed.isEmpty || trimmed.length > 64 || !_tenantSlugPattern.hasMatch(trimmed)) {
    return null;
  }
  return trimmed;
}

/// Formats [durationSeconds] as `m:ss` or `h:mm:ss`. Invalid values yield `null`.
String? formatCourseVideoDuration(int? durationSeconds) {
  if (durationSeconds == null || durationSeconds < 0) {
    return null;
  }
  final hours = durationSeconds ~/ 3600;
  final minutes = (durationSeconds % 3600) ~/ 60;
  final seconds = durationSeconds % 60;
  final paddedSeconds = seconds.toString().padLeft(2, '0');
  if (hours > 0) {
    final paddedMinutes = minutes.toString().padLeft(2, '0');
    return '$hours:$paddedMinutes:$paddedSeconds';
  }
  return '$minutes:$paddedSeconds';
}
