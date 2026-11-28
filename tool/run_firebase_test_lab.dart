/// Builds the demo Patrol APK pair and optionally sends it to Firebase Test Lab.
///
/// Dry-run prints the gcloud command and does not call gcloud or patrol.
///
/// ```bash
/// dart run tool/run_firebase_test_lab.dart --dry-run
/// dart run tool/run_firebase_test_lab.dart --build-only
/// dart run tool/run_firebase_test_lab.dart
/// ```
library;

import 'dart:io';

import 'firebase_test_lab_support.dart';

Future<void> main(List<String> args) async {
  if (args.contains('--help') || args.contains('-h')) {
    _printHelp();
    return;
  }

  final dryRun = args.contains('--dry-run');
  final buildOnly = args.contains('--build-only');
  final target = _flag(args, '--target') ?? defaultFtlTarget;
  final backendName = _flag(args, '--backend') ?? 'firebase-test-lab';
  final device = _flag(args, '--device') ?? primaryFtlDevice;
  final timeout = _flag(args, '--timeout') ?? defaultFtlTimeout;
  final project =
      _flag(args, '--project') ?? Platform.environment['FTL_PROJECT_ID'];
  final resultsBucket = normalizeResultsBucket(
    _flag(args, '--results-bucket') ??
        Platform.environment['FTL_RESULTS_BUCKET'],
  );

  final DeviceFarmBackend backend;
  try {
    backend = backendByName(backendName);
  } on ArgumentError catch (error) {
    stderr.writeln(error.message);
    exit(64);
  }

  final projectId = (project == null || project.trim().isEmpty)
      ? null
      : project.trim();
  if (projectId == null) {
    stdout.writeln(
      'FTL_PROJECT_ID is not set. Export it to the neutral GCP project id '
      'before a real run. Dry-run still prints the command.',
    );
  }

  final shownProject = projectId ?? '<FTL_PROJECT_ID>';
  final request = DeviceFarmRequest(
    appApkPath: _appApkPlaceholder(),
    testApkPath: _testApkPlaceholder(),
    projectId: shownProject,
    device: device,
    timeout: timeout,
    resultsBucket: resultsBucket,
  );

  List<String> gcloudArgs;
  try {
    gcloudArgs = backend.runArguments(request);
  } on UnsupportedError catch (error) {
    stderr.writeln(error.message);
    exit(64);
  }

  stdout.writeln('patrol ${patrolBuildAndroidArgs(target: target).join(' ')}');
  stdout.writeln('gcloud ${gcloudArgs.join(' ')}');
  if (device == primaryFtlDevice) {
    stdout.writeln(
      'Fallback only if yogi API 37 is rejected: $fallbackFtlDevice',
    );
  }

  if (dryRun) {
    stdout.writeln('Dry-run: did not call patrol or gcloud.');
    return;
  }

  if (projectId == null) {
    stderr.writeln('Refusing to build or upload without FTL_PROJECT_ID.');
    exit(64);
  }

  final appDir = Directory('apps/demo');
  if (!appDir.existsSync()) {
    stderr.writeln('apps/demo is missing. Run this from the repo root.');
    exit(64);
  }
  final testFile = File('${appDir.path}/$target');
  if (!testFile.existsSync()) {
    stderr.writeln('Target test file not found: ${testFile.path}');
    exit(64);
  }

  final patrol = _resolveOnPath(
    'patrol',
    extra: ['${Platform.environment['HOME']}/.pub-cache/bin/patrol'],
  );
  if (patrol == null) {
    stderr.writeln(
      'patrol CLI not found. Install the matching CLI: '
      'dart pub global activate patrol_cli 4.8.0',
    );
    exit(127);
  }

  stdout.writeln('Running patrol build android...');
  final build = await Process.run(
    patrol,
    patrolBuildAndroidArgs(target: target),
    workingDirectory: appDir.path,
  );
  stdout.write(build.stdout);
  if (build.exitCode != 0) {
    stderr.write(build.stderr);
    stderr.writeln('patrol build android failed (${build.exitCode}).');
    exit(build.exitCode);
  }

  final appApk = _firstExisting(appDir.path, [
    'build/app/outputs/apk/debug/app-debug.apk',
    'build/app/outputs/flutter-apk/app-debug.apk',
  ]);
  final testApk = File(
    '${appDir.path}/build/app/outputs/apk/androidTest/debug/app-debug-androidTest.apk',
  );
  if (appApk == null || !testApk.existsSync()) {
    stderr.writeln('Patrol did not write the app and test APKs.');
    exit(65);
  }

  final refusal = await _packageRefusal(appApk);
  if (refusal != null) {
    stderr.writeln(refusal);
    exit(65);
  }
  stdout.writeln('Verified package $demoAndroidPackageId.');

  if (buildOnly) {
    stdout.writeln('Build complete (--build-only).');
    return;
  }

  final gcloud = _resolveOnPath(
    'gcloud',
    extra: [
      '${Platform.environment['HOME']}/google-cloud-sdk/bin/gcloud',
      '/opt/homebrew/bin/gcloud',
      '/usr/local/bin/gcloud',
    ],
  );
  if (gcloud == null) {
    stderr.writeln(
      'gcloud CLI not found. Install Cloud SDK 417 or newer and run gcloud auth login.',
    );
    exit(127);
  }

  final version = await Process.run(gcloud, ['version']);
  final versionText = '${version.stdout}${version.stderr}';
  if (!gcloudMeetsMinimum(versionText)) {
    stderr.writeln(
      'gcloud must be major $minimumGcloudMajor or newer. Output was: $versionText',
    );
    exit(64);
  }

  Future<ProcessResult> upload(String selectedDevice) {
    final selected = DeviceFarmRequest(
      appApkPath: appApk.path,
      testApkPath: testApk.path,
      projectId: projectId,
      device: selectedDevice,
      timeout: timeout,
      resultsBucket: resultsBucket,
    );
    return Process.run(gcloud, backend.runArguments(selected));
  }

  var result = await upload(device);
  stdout.write(result.stdout);
  if (result.exitCode != 0) {
    final stderrText = result.stderr.toString();
    stderr.write(stderrText);
    final next = fallbackDeviceAfterRejection(
      device: device,
      stderrText: stderrText,
      exitCode: result.exitCode,
    );
    if (next == null) {
      stderr.writeln('Test Lab run failed (${result.exitCode}).');
      exit(result.exitCode);
    }
    stderr.writeln('yogi API 37 was rejected. Retrying once on rango API 36.');
    result = await upload(next);
    stdout.write(result.stdout);
    if (result.exitCode != 0) {
      stderr.write(result.stderr);
      stderr.writeln('Test Lab run failed (${result.exitCode}).');
      exit(result.exitCode);
    }
  }

  stdout.writeln('Test Lab run finished.');
}

String _appApkPlaceholder() =>
    'apps/demo/build/app/outputs/apk/debug/app-debug.apk';

String _testApkPlaceholder() =>
    'apps/demo/build/app/outputs/apk/androidTest/debug/app-debug-androidTest.apk';

Future<String?> _packageRefusal(File apk) async {
  final tools = _resolveAaptBinaries();
  if (tools == null) {
    return 'aapt not found. Set ANDROID_HOME and install Android build-tools.';
  }
  if (tools.aapt2 != null) {
    final result = await Process.run(tools.aapt2!, [
      'dump',
      'packagename',
      apk.path,
    ]);
    final name = packageNameFromAaptDump(
      exitCode: result.exitCode,
      stdout: result.stdout.toString(),
      stderr: result.stderr.toString(),
    );
    if (name != null) {
      return packageUploadRefusal(ApkBadging(packageName: name));
    }
  }
  if (tools.aapt != null) {
    final result = await Process.run(tools.aapt!, [
      'dump',
      'badging',
      apk.path,
    ]);
    final name = packageNameFromAaptDump(
      exitCode: result.exitCode,
      stdout: result.stdout.toString(),
      stderr: result.stderr.toString(),
    );
    if (name != null) {
      return packageUploadRefusal(ApkBadging(packageName: name));
    }
    return 'aapt dump badging failed (${result.exitCode}).';
  }
  return 'aapt2 dump packagename failed.';
}

class _AaptBinaries {
  const _AaptBinaries({this.aapt2, this.aapt});

  final String? aapt2;
  final String? aapt;
}

_AaptBinaries? _resolveAaptBinaries() {
  final sdk =
      Platform.environment['ANDROID_HOME'] ??
      Platform.environment['ANDROID_SDK_ROOT'];
  if (sdk == null || sdk.isEmpty) {
    return null;
  }
  final buildTools = Directory('$sdk/build-tools');
  if (!buildTools.existsSync()) {
    return null;
  }
  final versions =
      buildTools
          .listSync()
          .whereType<Directory>()
          .map((dir) => dir.path)
          .toList()
        ..sort((a, b) => b.compareTo(a));
  for (final dir in versions) {
    final aapt2 = File('$dir/aapt2');
    final aapt = File('$dir/aapt');
    final hasAapt2 = aapt2.existsSync();
    final hasAapt = aapt.existsSync();
    if (!hasAapt2 && !hasAapt) {
      continue;
    }
    return _AaptBinaries(
      aapt2: hasAapt2 ? aapt2.path : null,
      aapt: hasAapt ? aapt.path : null,
    );
  }
  return null;
}

File? _firstExisting(String root, List<String> relativePaths) {
  for (final relative in relativePaths) {
    final file = File('$root/$relative');
    if (file.existsSync()) {
      return file;
    }
  }
  return null;
}

String? _resolveOnPath(String name, {List<String> extra = const []}) {
  return firstExistingExecutable(
    name: name,
    pathSegments: _pathSegments(),
    extraCandidates: extra,
    currentDirectory: Directory.current.path,
    exists: (path) => File(path).existsSync(),
    isExecutable: _candidateIsExecutable,
  );
}

bool _candidateIsExecutable(String path) {
  if (Platform.isWindows) {
    return true;
  }
  try {
    return FileStat.statSync(path).mode & 0x49 != 0;
  } on FileSystemException {
    return false;
  }
}

List<String> _pathSegments() {
  final raw = Platform.environment['PATH'] ?? '';
  final delimiter = Platform.isWindows ? ';' : ':';
  return raw.split(delimiter).where((segment) => segment.isNotEmpty).toList();
}

String? _flag(List<String> args, String name) {
  final index = args.indexOf(name);
  if (index != -1 && index + 1 < args.length) {
    return args[index + 1];
  }
  for (final arg in args) {
    if (arg.startsWith('$name=')) {
      return arg.substring(name.length + 1);
    }
  }
  return null;
}

void _printHelp() {
  stdout.writeln('''
Demo Firebase Test Lab runner

  dart run tool/run_firebase_test_lab.dart --dry-run
  dart run tool/run_firebase_test_lab.dart --build-only
  dart run tool/run_firebase_test_lab.dart

Environment:
  FTL_PROJECT_ID        Neutral GCP project. Required except for --dry-run.
  FTL_RESULTS_BUCKET    Optional results bucket. gs:// is stripped.

Flags:
  --dry-run             Print commands. Do not call patrol or gcloud.
  --build-only          Build and check the package id. Do not upload.
  --target <path>       Patrol target. Default: $defaultFtlTarget
  --device <spec>       Default: $primaryFtlDevice
  --timeout <duration>  Default: $defaultFtlTimeout
  --project <id>        Overrides FTL_PROJECT_ID.
  --results-bucket <b>  Overrides FTL_RESULTS_BUCKET.
  --backend <name>      firebase-test-lab (default) or developer-device-platform.
''');
}
