import 'dart:convert';

/// Whether [output] from `dart pub publish` explicitly reports a duplicate.
///
/// A generic "Failed to upload the package" line is not explicit. Pub prints
/// that for many failures and often hides the HTTP status.
bool forgejoOutputSaysDuplicate(String output) {
  final lower = output.toLowerCase();
  return output.contains('409') || lower.contains('already');
}

/// Whether a failed publish can be treated as "this version is already there".
///
/// Explicit duplicate text counts on its own. The generic upload failure
/// counts only when [versionAlreadyListed] is true, because that registry
/// read is the evidence pub omitted.
bool forgejoFailureIsIdempotentDuplicate(String output, {required bool versionAlreadyListed}) {
  if (forgejoOutputSaysDuplicate(output)) return true;
  if (!versionAlreadyListed) return false;
  return output.toLowerCase().contains('failed to upload the package');
}

/// Pub protocol URL for one [version] of [package] under a Forgejo [baseUrl].
Uri forgejoPackageVersionUri(String baseUrl, String package, String version) {
  final base = _stripTrailingSlash(baseUrl);
  return Uri.parse('$base/api/packages/$package/versions/$version');
}

/// Pub protocol metadata URL for [package] under a Forgejo [baseUrl].
Uri forgejoPackageMetadataUri(String baseUrl, String package) {
  final base = _stripTrailingSlash(baseUrl);
  return Uri.parse('$base/api/packages/$package');
}

/// Name and version from a `pubspec.yaml` body.
({String name, String version}) readPubspecIdentity(String pubspec) {
  String? name;
  String? version;
  for (final line in LineSplitter.split(pubspec)) {
    final trimmed = line.trim();
    if (name == null && trimmed.startsWith('name:')) {
      name = trimmed.substring('name:'.length).trim();
    } else if (version == null && trimmed.startsWith('version:')) {
      version = trimmed.substring('version:'.length).trim().replaceAll('"', '').replaceAll("'", '');
    }
  }
  if (name == null || name.isEmpty || version == null || version.isEmpty) {
    throw StateError('pubspec is missing name or version');
  }
  return (name: name, version: version);
}

/// Strips `resolution: workspace`, sets `publish_to:` to [baseUrl], and
/// rewrites a path dependency on `refuge_core` to a hosted dependency.
String rewritePubspecForPublish(String raw, {required String baseUrl}) {
  final lines = LineSplitter.split(raw).toList();
  final hasPublishTo = lines.any((line) => line.trim().startsWith('publish_to:'));
  final out = <String>[];
  var inDeps = false;
  var skipPathLine = false;
  var refugeCoreIndent = 0;

  for (var i = 0; i < lines.length; i++) {
    final line = lines[i];
    final trimmed = line.trim();
    final indent = line.length - line.trimLeft().length;

    if (trimmed.startsWith('resolution:')) {
      continue;
    }

    if (trimmed.startsWith('name:') && !hasPublishTo) {
      out.add(line);
      out.add('publish_to: $baseUrl');
      continue;
    }

    if (trimmed.startsWith('publish_to:')) {
      out.add('publish_to: $baseUrl');
      continue;
    }

    if (trimmed == 'dependencies:' || trimmed == 'dev_dependencies:') {
      inDeps = true;
      skipPathLine = false;
      out.add(line);
      continue;
    }
    if (inDeps && line.isNotEmpty && !line.startsWith(' ')) {
      inDeps = false;
      skipPathLine = false;
    }

    if (skipPathLine) {
      if (inDeps &&
          indent > refugeCoreIndent &&
          (trimmed.startsWith('path:') ||
              trimmed.startsWith('hosted:') ||
              trimmed.startsWith('version:'))) {
        continue;
      }
      skipPathLine = false;
    }

    if (inDeps &&
        (trimmed == 'refuge_core:' || trimmed == 'refuge_testing:' || trimmed == 'refuge_ui:')) {
      out.add(line);
      out.add('    hosted: $baseUrl');
      out.add(trimmed == 'refuge_testing:' ? '    version: ^0.1.0' : '    version: ^0.2.0');
      refugeCoreIndent = indent;
      skipPathLine = true;
      continue;
    }

    out.add(line);
  }
  if (!out.any((line) => line.trim().startsWith('publish_to:'))) {
    out.insert(0, 'publish_to: $baseUrl');
  }
  return '${out.join('\n')}\n';
}

String _stripTrailingSlash(String baseUrl) =>
    baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl;
