/// Command builder for the demo Firebase Test Lab runner.
///
/// The gcloud flags stay in [FirebaseTestLabBackend] so a later backend can
/// replace them. Firebase Test Lab shuts down on 2027-09-30. The replacement
/// is Developer Device Platform (`gcloud beta device-run`).
library;

import 'dart:io';

/// Pixel 11 Pro Fold on API 37. This is the only device a normal run requests.
const primaryFtlDevice = 'model=yogi,version=37,locale=en,orientation=portrait';

/// Pixel 10 Pro Fold on API 36. Used once, and only when [primaryFtlDevice] is rejected.
const fallbackFtlDevice =
    'model=rango,version=36,locale=en,orientation=portrait';

/// Default Test Lab timeout for the home smoke.
const defaultFtlTimeout = '15m';

/// Patrol target for the demo home smoke.
const defaultFtlTarget = 'integration_test/home_smoke_test.dart';

/// Android application id the upload is allowed to carry.
const demoAndroidPackageId = 'com.refugesite.demo';

/// Oldest `gcloud` major version this runner will call.
const minimumGcloudMajor = 417;

/// One Test Lab (or future device-farm) invocation.
class DeviceFarmRequest {
  /// Creates a request. [resultsBucket] may include a `gs://` prefix.
  const DeviceFarmRequest({
    required this.appApkPath,
    required this.testApkPath,
    required this.projectId,
    required this.device,
    required this.timeout,
    this.resultsBucket,
  });

  /// Debug app APK.
  final String appApkPath;

  /// Android instrumentation APK.
  final String testApkPath;

  /// GCP project id. Comes from `FTL_PROJECT_ID` for a real run.
  final String projectId;

  /// gcloud `--device` value.
  final String device;

  /// gcloud `--timeout` value.
  final String timeout;

  /// Optional Cloud Storage bucket. A `gs://` prefix is stripped.
  final String? resultsBucket;
}

/// A cloud device backend. Just recipes stay the same when this changes.
abstract class DeviceFarmBackend {
  /// Stable name used by `--backend`.
  String get name;

  /// Arguments for the backend CLI, without the executable name.
  List<String> runArguments(DeviceFarmRequest request);
}

/// `gcloud firebase test android run` for the demo smoke.
class FirebaseTestLabBackend implements DeviceFarmBackend {
  /// Creates the Firebase Test Lab backend.
  const FirebaseTestLabBackend();

  @override
  String get name => 'firebase-test-lab';

  @override
  List<String> runArguments(DeviceFarmRequest request) {
    final bucket = normalizeResultsBucket(request.resultsBucket);
    return [
      'firebase',
      'test',
      'android',
      'run',
      '--type',
      'instrumentation',
      '--app',
      request.appApkPath,
      '--test',
      request.testApkPath,
      '--use-orchestrator',
      '--environment-variables',
      'clearPackageData=true',
      '--device',
      request.device,
      '--timeout',
      request.timeout,
      '--project',
      request.projectId,
      if (bucket != null) ...['--results-bucket', bucket],
    ];
  }
}

/// Placeholder for `gcloud beta device-run` after Test Lab shuts down.
class DeveloperDevicePlatformBackend implements DeviceFarmBackend {
  /// Creates the not-yet-wired replacement backend.
  const DeveloperDevicePlatformBackend();

  @override
  String get name => 'developer-device-platform';

  @override
  List<String> runArguments(DeviceFarmRequest request) {
    throw UnsupportedError(
      'Developer Device Platform is not wired. Firebase Test Lab shuts down '
      'on 2027-09-30. The replacement command is gcloud beta device-run.',
    );
  }
}

/// Returns the backend named [name].
DeviceFarmBackend backendByName(String name) {
  switch (name) {
    case 'firebase-test-lab':
      return const FirebaseTestLabBackend();
    case 'developer-device-platform':
      return const DeveloperDevicePlatformBackend();
    default:
      throw ArgumentError('Unknown device farm backend: $name');
  }
}

/// Strips `gs://` and slashes from a bucket name. Empty input becomes null.
String? normalizeResultsBucket(String? raw) {
  if (raw == null) {
    return null;
  }
  var value = raw.trim();
  if (value.isEmpty) {
    return null;
  }
  if (value.startsWith('gs://')) {
    value = value.substring('gs://'.length);
  }
  while (value.endsWith('/')) {
    value = value.substring(0, value.length - 1);
  }
  if (value.isEmpty) {
    return null;
  }
  return value;
}

/// Package name read from `aapt dump badging`.
class ApkBadging {
  /// Creates a parsed badging record.
  const ApkBadging({required this.packageName});

  /// Android package name.
  final String packageName;
}

/// Reads the package name from `aapt dump badging` text.
ApkBadging? parseAaptBadging(String aaptOutput) {
  final packageMatch = RegExp(
    r"package: name='([^']+)'",
  ).firstMatch(aaptOutput);
  if (packageMatch == null) {
    return null;
  }
  return ApkBadging(packageName: packageMatch.group(1)!);
}

/// Package id from `aapt2 dump packagename` or legacy `aapt dump badging`.
///
/// Exit 0 with a single application id is `aapt2 dump packagename`. A
/// non-zero exit still counts when `package: name='...'` was printed. Legacy
/// aapt does that when `android:icon` is a framework drawable that is not
/// stored in the APK.
String? packageNameFromAaptDump({
  required int exitCode,
  String stdout = '',
  String stderr = '',
}) {
  if (exitCode == 0) {
    final fromAapt2 = _singlePackageName(stdout);
    if (fromAapt2 != null) {
      return fromAapt2;
    }
  }
  return parseAaptBadging('$stdout\n$stderr')?.packageName;
}

/// Starts one aapt binary. Throws [ProcessException] when it cannot start.
typedef AaptProcessRunner =
    Future<ProcessResult> Function(String executable, List<String> arguments);

/// Upload refusal after probing aapt2, then legacy aapt.
///
/// A [ProcessException] from aapt2 is ignored so legacy aapt can still read
/// the package. Null means the package is [demoAndroidPackageId].
Future<String?> packageRefusalFromAaptProbes({
  required String apkPath,
  String? aapt2,
  String? aapt,
  required AaptProcessRunner run,
}) async {
  if (aapt2 != null) {
    try {
      final result = await run(aapt2, ['dump', 'packagename', apkPath]);
      final name = packageNameFromAaptDump(
        exitCode: result.exitCode,
        stdout: result.stdout.toString(),
        stderr: result.stderr.toString(),
      );
      if (name != null) {
        return packageUploadRefusal(ApkBadging(packageName: name));
      }
    } on ProcessException {
      // aapt2 is present but cannot start. Legacy aapt may still work.
    }
  }
  if (aapt != null) {
    try {
      final result = await run(aapt, ['dump', 'badging', apkPath]);
      final name = packageNameFromAaptDump(
        exitCode: result.exitCode,
        stdout: result.stdout.toString(),
        stderr: result.stderr.toString(),
      );
      if (name != null) {
        return packageUploadRefusal(ApkBadging(packageName: name));
      }
      return 'aapt dump badging failed (${result.exitCode}).';
    } on ProcessException {
      return 'aapt dump badging failed (could not start).';
    }
  }
  return 'aapt2 dump packagename failed.';
}

/// Newest `aapt2` and legacy `aapt` found under build-tools.
class AaptBinaries {
  /// Creates a pair. Either path may be missing.
  const AaptBinaries({this.aapt2, this.aapt});

  /// Path to `aapt2`, when one is installed.
  final String? aapt2;

  /// Path to legacy `aapt`, when one is installed.
  final String? aapt;
}

/// Newest path for each binary, searched on its own.
///
/// A newer build-tools directory that has only `aapt2` does not hide `aapt`
/// in an older directory. [buildToolDirs] are version directories. Null when
/// neither binary exists.
AaptBinaries? pickAaptBinaries(
  List<String> buildToolDirs, {
  required bool Function(String path) exists,
}) {
  final versions = [...buildToolDirs]..sort((a, b) => b.compareTo(a));
  String? aapt2;
  String? aapt;
  for (final dir in versions) {
    final aapt2Path = '$dir/aapt2';
    final aaptPath = '$dir/aapt';
    if (aapt2 == null && exists(aapt2Path)) {
      aapt2 = aapt2Path;
    }
    if (aapt == null && exists(aaptPath)) {
      aapt = aaptPath;
    }
    if (aapt2 != null && aapt != null) {
      break;
    }
  }
  if (aapt2 == null && aapt == null) {
    return null;
  }
  return AaptBinaries(aapt2: aapt2, aapt: aapt);
}

/// One application id, which is what `aapt2 dump packagename` prints.
String? _singlePackageName(String stdout) {
  final lines = stdout
      .split(RegExp(r'\r?\n'))
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .toList();
  if (lines.length != 1) {
    return null;
  }
  final name = lines.single;
  if (!RegExp(
    r'^[A-Za-z][A-Za-z0-9_]*(\.[A-Za-z][A-Za-z0-9_]*)+$',
  ).hasMatch(name)) {
    return null;
  }
  return name;
}

/// A refusal reason when [badging] is not the demo app, or null when it is.
String? packageUploadRefusal(ApkBadging badging) {
  if (badging.packageName != demoAndroidPackageId) {
    return 'Refusing upload: expected package $demoAndroidPackageId, '
        'got ${badging.packageName}.';
  }
  return null;
}

/// gcloud exit code for an unsupported device or API combination.
const unsupportedDeviceExitCode = 18;

/// The rango/API 36 device when yogi/API 37 was rejected.
///
/// A model-only message, an API-only message, or exit code
/// [unsupportedDeviceExitCode] each count. Permission errors do not switch
/// devices. The fallback itself is not retried.
String? fallbackDeviceAfterRejection({
  required String device,
  required String stderrText,
  int? exitCode,
}) {
  if (device != primaryFtlDevice) {
    return null;
  }
  final lower = stderrText.toLowerCase();
  if (lower.contains('permission_denied') ||
      lower.contains('storage.objects.create')) {
    return null;
  }
  if (exitCode == unsupportedDeviceExitCode) {
    return fallbackFtlDevice;
  }
  final rejected =
      lower.contains('not found') ||
      lower.contains('invalid') ||
      lower.contains('not a valid') ||
      lower.contains('unsupported') ||
      lower.contains('not supported') ||
      lower.contains('does not exist') ||
      lower.contains('unrecognized') ||
      lower.contains('unavailable');
  final mentionsModel = lower.contains('yogi');
  final mentionsApi =
      RegExp(r'\b(?:api(?:\s+level)?|version)\s*37\b').hasMatch(lower) ||
      RegExp("['\"]37['\"]").hasMatch(lower);
  if (rejected && (mentionsModel || mentionsApi)) {
    return fallbackFtlDevice;
  }
  return null;
}

/// First [name] on [pathSegments], then [extraCandidates] when PATH has none.
///
/// [exists] decides whether a candidate is present so tests do not need a disk.
/// When [currentDirectory] is set, a relative hit is returned as an absolute
/// path so a later process can use another working directory.
String? firstExistingExecutable({
  required String name,
  required List<String> pathSegments,
  List<String> extraCandidates = const [],
  required bool Function(String path) exists,
  bool Function(String path)? isExecutable,
  String? currentDirectory,
}) {
  bool usable(String path) {
    if (!exists(path)) {
      return false;
    }
    if (isExecutable != null && !isExecutable(path)) {
      return false;
    }
    return true;
  }

  for (final segment in pathSegments) {
    if (segment.isEmpty) {
      continue;
    }
    final candidate = segment.endsWith('/')
        ? '$segment$name'
        : '$segment/$name';
    if (usable(candidate)) {
      return _absoluteExecutable(candidate, currentDirectory);
    }
  }
  for (final extra in extraCandidates) {
    if (usable(extra)) {
      return _absoluteExecutable(extra, currentDirectory);
    }
  }
  return null;
}

/// Absolute form of [path]. Relative paths join [currentDirectory].
String _absoluteExecutable(String path, String? currentDirectory) {
  if (currentDirectory == null || currentDirectory.isEmpty) {
    return path;
  }
  if (path.startsWith('/') || RegExp(r'^[A-Za-z]:[\\/]').hasMatch(path)) {
    return _collapsePath(path);
  }
  final base = currentDirectory.endsWith('/')
      ? currentDirectory.substring(0, currentDirectory.length - 1)
      : currentDirectory;
  return _collapsePath('$base/$path');
}

/// Drops empty and `.` segments. `..` stays so a symlink parent is not rewritten.
String _collapsePath(String path) {
  final absolute = path.startsWith('/');
  final parts = <String>[];
  for (final part in path.split('/')) {
    if (part.isEmpty || part == '.') {
      continue;
    }
    parts.add(part);
  }
  final joined = parts.join('/');
  return absolute ? '/$joined' : joined;
}

/// Whether [versionOutput] from `gcloud version` is major [minimumGcloudMajor] or newer.
bool gcloudMeetsMinimum(String versionOutput) {
  final match = RegExp(r'Google Cloud SDK (\d+)\.').firstMatch(versionOutput);
  if (match == null) {
    return false;
  }
  final major = int.tryParse(match.group(1)!);
  if (major == null) {
    return false;
  }
  return major >= minimumGcloudMajor;
}

/// `patrol build android` arguments for [target].
List<String> patrolBuildAndroidArgs({required String target}) => [
  'build',
  'android',
  '--target',
  target,
];
