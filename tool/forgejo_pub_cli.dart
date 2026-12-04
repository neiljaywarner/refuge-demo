import 'dart:convert';
import 'dart:io';

/// Pure-Dart CLI for publishing workspace packages to Forgejo Pub and
/// verifying private registry behavior (auth, metadata, idempotency).
///
/// Never stores or prints `FORGEJO_PUB_TOKEN`; reads it from the environment
/// or `--token` and stages each package in a temporary directory where
/// `resolution: workspace` is stripped, `publish_to:` is set to the target
/// registry URL, and internal path dependencies are rewritten to `hosted:`
/// before running `dart pub publish --force` (or `flutter pub publish --force`
/// for Flutter packages).
Future<void> main(List<String> args) async {
  if (args.isEmpty || args.contains('--help') || args.contains('-h')) {
    _printUsage();
    exitCode = args.isEmpty ? 64 : 0;
    return;
  }

  final command = args.first;
  final rest = args.sublist(1);
  final baseUrl =
      _argValue(rest, '--url') ??
      Platform.environment['FORGEJO_PUB_URL'] ??
      'https://pub.refugesite.com/api/packages/refuge/pub';
  final token =
      _argValue(rest, '--token') ??
      Platform.environment['FORGEJO_PUB_TOKEN'] ??
      '';
  final packages = _parsePackages(rest);

  switch (command) {
    case 'publish':
      if (token.isEmpty) {
        stderr.writeln('FORGEJO_PUB_TOKEN or --token is required for publish.');
        exitCode = 64;
        return;
      }
      await _publishAll(
        baseUrl: baseUrl,
        token: token,
        packages: packages,
        allowDuplicate: true,
      );
    case 'verify':
      if (token.isEmpty) {
        stderr.writeln('FORGEJO_PUB_TOKEN or --token is required for verify.');
        exitCode = 64;
        return;
      }
      await _verifyRegistry(baseUrl: baseUrl, token: token, packages: packages);
    default:
      stderr.writeln('Unknown command: $command');
      _printUsage();
      exitCode = 64;
  }
}

void _printUsage() {
  stdout.writeln('''
Usage: dart run tool/forgejo_pub_cli.dart <publish|verify> [options]

Commands:
  publish   Stage workspace packages, strip resolution: workspace, and publish
  verify    Publish packages, test duplicate 409 idempotency, and check 401/200

Options:
  --url <url>         Forgejo Pub endpoint (or FORGEJO_PUB_URL)
  --token <token>     Forgejo access token (or FORGEJO_PUB_TOKEN)
  --packages <list>   Comma-separated package dirs (default: packages/refuge_core,packages/refuge_ui)
  -h, --help          Show this help message
''');
}

List<String> _parsePackages(List<String> args) {
  final raw = _argValue(args, '--packages');
  if (raw == null || raw.trim().isEmpty) {
    return ['packages/refuge_core', 'packages/refuge_ui'];
  }
  return raw
      .split(',')
      .map((e) => e.trim())
      .where((e) => e.isNotEmpty)
      .toList();
}

String? _argValue(List<String> args, String flag) {
  for (var i = 0; i < args.length - 1; i++) {
    if (args[i] == flag) return args[i + 1];
  }
  return null;
}

Future<void> _publishAll({
  required String baseUrl,
  required String token,
  required List<String> packages,
  bool allowDuplicate = false,
}) async {
  for (final pkgDir in packages) {
    await _publishPackage(
      pkgDir: pkgDir,
      baseUrl: baseUrl,
      token: token,
      allowDuplicate: allowDuplicate,
    );
  }
}

/// True only for a confirmed duplicate version (HTTP 409 or an explicit
/// "already" message). Generic upload failures are not duplicates.
bool _isDuplicatePublish(String output) {
  final lower = output.toLowerCase();
  return output.contains('409') || lower.contains('already');
}

/// Stages [pkgDir] in a temporary directory, rewrites its `pubspec.yaml` for
/// standalone publishing, registers [token] with `dart pub token add`, and
/// runs `dart pub publish --force` (or `flutter pub publish --force`).
Future<void> _publishPackage({
  required String pkgDir,
  required String baseUrl,
  required String token,
  bool allowDuplicate = false,
}) async {
  final sourceDir = Directory(pkgDir);
  if (!sourceDir.existsSync()) {
    throw StateError('Package directory not found: $pkgDir');
  }

  final tempDir = await Directory.systemTemp.createTemp('refuge_pub_stage_');
  // Isolated from the operator's pub credentials. `token add` would otherwise
  // replace a saved token for [baseUrl] in the default PUB_CACHE.
  final credentialCache = await Directory.systemTemp.createTemp(
    'refuge_pub_credentials_',
  );
  try {
    await _copyDirectory(sourceDir, tempDir);
    final stagedLicense = File('${tempDir.path}/LICENSE');
    final rootLicense = File('LICENSE');
    if (!stagedLicense.existsSync() && rootLicense.existsSync()) {
      await rootLicense.copy(stagedLicense.path);
    }

    final pubspecFile = File('${tempDir.path}/pubspec.yaml');
    final rawPubspec = await pubspecFile.readAsString();
    final isFlutter =
        rawPubspec.contains('sdk: flutter') ||
        rawPubspec.contains('\n  flutter:');
    final rewritten = _rewritePubspecForPublish(rawPubspec, baseUrl: baseUrl);
    await pubspecFile.writeAsString(rewritten);

    final publishEnv = {
      ...Platform.environment,
      'FORGEJO_PUB_TOKEN': token,
      'PUB_CACHE': credentialCache.path,
    };

    final tokenResult = await Process.run(
      'dart',
      ['pub', 'token', 'add', baseUrl, '--env-var=FORGEJO_PUB_TOKEN'],
      workingDirectory: tempDir.path,
      environment: publishEnv,
    );
    if (tokenResult.exitCode != 0) {
      throw ProcessException(
        'dart',
        ['pub', 'token', 'add'],
        '${tokenResult.stdout}\n${tokenResult.stderr}',
        tokenResult.exitCode,
      );
    }

    final pubTool = isFlutter ? 'flutter' : 'dart';
    final pubResult = await Process.run(
      pubTool,
      ['pub', 'publish', '--force'],
      workingDirectory: tempDir.path,
      environment: publishEnv,
    );
    final output = '${pubResult.stdout}\n${pubResult.stderr}';
    if (pubResult.exitCode != 0) {
      if (allowDuplicate && _isDuplicatePublish(output)) {
        stdout.writeln('Idempotent duplicate publish for $pkgDir (409).');
        return;
      }
      throw ProcessException(
        pubTool,
        ['pub', 'publish', '--force'],
        output,
        pubResult.exitCode,
      );
    }
    stdout.writeln('Published $pkgDir to $baseUrl');
  } finally {
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
    if (credentialCache.existsSync()) {
      await credentialCache.delete(recursive: true);
    }
  }
}

/// Strips `resolution: workspace`, rewrites `publish_to:` to [baseUrl], and
/// converts internal `refuge_core` path dependencies into `hosted:` deps.
String _rewritePubspecForPublish(String raw, {required String baseUrl}) {
  final lines = LineSplitter.split(raw).toList();
  final hasPublishTo = lines.any(
    (line) => line.trim().startsWith('publish_to:'),
  );
  final out = <String>[];
  var inDeps = false;
  var skipPathLine = false;

  for (var i = 0; i < lines.length; i++) {
    final line = lines[i];
    final trimmed = line.trim();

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
      out.add(line);
      continue;
    }
    if (inDeps && line.isNotEmpty && !line.startsWith(' ')) {
      inDeps = false;
    }

    if (skipPathLine) {
      if (trimmed.startsWith('path:')) {
        skipPathLine = false;
        continue;
      }
      skipPathLine = false;
    }

    if (inDeps && trimmed == 'refuge_core:') {
      out.add(line);
      out.add('    hosted: $baseUrl');
      out.add('    version: ^0.1.0');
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

Future<void> _copyDirectory(Directory src, Directory dst) async {
  await for (final entity in src.list(recursive: false)) {
    final name = entity.uri.pathSegments.where((s) => s.isNotEmpty).last;
    if (name == '.dart_tool' || name == 'build') continue;
    final targetPath = '${dst.path}/$name';
    if (entity is Directory) {
      final subDst = await Directory(targetPath).create(recursive: true);
      await _copyDirectory(entity, subDst);
    } else if (entity is File) {
      await entity.copy(targetPath);
    }
  }
}

Future<void> _verifyRegistry({
  required String baseUrl,
  required String token,
  required List<String> packages,
}) async {
  await _publishAll(baseUrl: baseUrl, token: token, packages: packages);
  await _publishPackage(
    pkgDir: packages.first,
    baseUrl: baseUrl,
    token: token,
    allowDuplicate: true,
  );

  final client = HttpClient();
  try {
    for (final pkgDir in packages) {
      final pkgName = pkgDir.split('/').last;
      final metaUri = Uri.parse('$baseUrl/api/packages/$pkgName');

      final anonReq = await client.getUrl(metaUri);
      final anonRes = await anonReq.close();
      await anonRes.drain<void>();
      if (anonRes.statusCode != 401 && anonRes.statusCode != 403) {
        throw StateError(
          'Expected 401/403 for anonymous request to $metaUri, got ${anonRes.statusCode}',
        );
      }

      final authReq = await client.getUrl(metaUri);
      authReq.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      final authRes = await authReq.close();
      await authRes.drain<void>();
      if (authRes.statusCode != 200) {
        throw StateError(
          'Expected 200 for authenticated request to $metaUri, got ${authRes.statusCode}',
        );
      }
      stdout.writeln(
        'Verified $metaUri (anon=${anonRes.statusCode}, auth=200)',
      );
    }
  } finally {
    client.close(force: true);
  }
}
