import 'dart:io';

import 'package:test/test.dart';

import '../tool/firebase_test_lab_support.dart';

void main() {
  test('dry-run command names yogi, the orchestrator, and the project', () {
    final args = const FirebaseTestLabBackend().runArguments(
      const DeviceFarmRequest(
        appApkPath: 'apps/demo/build/app/outputs/apk/debug/app-debug.apk',
        testApkPath:
            'apps/demo/build/app/outputs/apk/androidTest/debug/app-debug-androidTest.apk',
        projectId: 'neutral-demo',
        device: primaryFtlDevice,
        timeout: defaultFtlTimeout,
      ),
    );

    expect(args, containsAll(['firebase', 'test', 'android', 'run']));
    expect(args, containsAll(['--type', 'instrumentation']));
    expect(args, contains('--use-orchestrator'));
    expect(
      args,
      containsAll(['--environment-variables', 'clearPackageData=true']),
    );
    expect(
      args,
      containsAll([
        '--device',
        'model=yogi,version=37,locale=en,orientation=portrait',
      ]),
    );
    expect(args, containsAll(['--timeout', '15m']));
    expect(args, containsAll(['--project', 'neutral-demo']));
    expect(args, isNot(contains('--results-bucket')));
  });

  test('a gs:// results bucket is passed without the scheme', () {
    final args = const FirebaseTestLabBackend().runArguments(
      const DeviceFarmRequest(
        appApkPath: 'app.apk',
        testApkPath: 'test.apk',
        projectId: 'neutral-demo',
        device: primaryFtlDevice,
        timeout: defaultFtlTimeout,
        resultsBucket: 'gs://demo-results/',
      ),
    );

    expect(args, containsAll(['--results-bucket', 'demo-results']));
  });

  test('an empty results bucket is omitted', () {
    expect(normalizeResultsBucket('  '), isNull);
    expect(normalizeResultsBucket(null), isNull);
  });

  test('aapt2 dump packagename is the demo package', () {
    final name = packageNameFromAaptDump(
      exitCode: 0,
      stdout: 'com.refugesite.demo\n',
    );

    expect(name, demoAndroidPackageId);
    expect(packageUploadRefusal(ApkBadging(packageName: name!)), isNull);
  });

  test('legacy aapt package line counts when badging exits 1', () {
    final name = packageNameFromAaptDump(
      exitCode: 1,
      stdout: "package: name='com.refugesite.demo' versionCode='1'\n",
      stderr:
          "AndroidManifest.xml:32: ERROR getting 'android:icon' attribute: "
          'attribute value reference does not exist\n',
    );

    expect(name, demoAndroidPackageId);
  });

  test('newest aapt2 does not hide an older aapt', () {
    final picked = pickAaptBinaries(
      ['/sdk/build-tools/35.0.0', '/sdk/build-tools/36.0.0'],
      exists: (path) =>
          path == '/sdk/build-tools/36.0.0/aapt2' ||
          path == '/sdk/build-tools/35.0.0/aapt',
    );

    expect(picked?.aapt2, '/sdk/build-tools/36.0.0/aapt2');
    expect(picked?.aapt, '/sdk/build-tools/35.0.0/aapt');
  });

  test('aapt2 that cannot start falls through to legacy aapt', () async {
    final calls = <String>[];
    final refusal = await packageRefusalFromAaptProbes(
      apkPath: 'app.apk',
      aapt2: '/sdk/aapt2',
      aapt: '/sdk/aapt',
      run: (executable, arguments) async {
        calls.add(executable);
        if (executable.endsWith('aapt2')) {
          throw ProcessException(executable, arguments, 'Permission denied');
        }
        return ProcessResult(
          0,
          1,
          "package: name='com.refugesite.demo' versionCode='1'\n",
          "AndroidManifest.xml:32: ERROR getting 'android:icon' attribute\n",
        );
      },
    );

    expect(calls, ['/sdk/aapt2', '/sdk/aapt']);
    expect(refusal, isNull);
  });

  test(
    'neither aapt probe yields a package so the upload is refused',
    () async {
      final refusal = await packageRefusalFromAaptProbes(
        apkPath: 'app.apk',
        aapt2: '/sdk/aapt2',
        aapt: '/sdk/aapt',
        run: (executable, arguments) async {
          if (executable.endsWith('aapt2')) {
            throw ProcessException(executable, arguments, 'Permission denied');
          }
          return ProcessResult(0, 1, '', 'not a package');
        },
      );

      expect(refusal, isNotNull);
    },
  );

  test('a dump with no package line is not a package', () {
    expect(
      packageNameFromAaptDump(
        exitCode: 1,
        stderr:
            "AndroidManifest.xml:32: ERROR getting 'android:icon' attribute: "
            'attribute value reference does not exist\n',
      ),
      isNull,
    );
  });

  test('upload is refused unless the package id is the demo app', () {
    expect(
      packageUploadRefusal(
        const ApkBadging(packageName: 'com.refugesite.demo'),
      ),
      isNull,
    );
    expect(
      packageUploadRefusal(const ApkBadging(packageName: 'com.example.other')),
      contains('com.refugesite.demo'),
    );
  });

  test(
    'yogi API 37 falls back to rango API 36 only when that device is rejected',
    () {
      expect(
        fallbackDeviceAfterRejection(
          device: primaryFtlDevice,
          stderrText: 'INVALID_ARGUMENT: model yogi version 37 was not found',
        ),
        fallbackFtlDevice,
      );
      expect(
        fallbackDeviceAfterRejection(
          device: primaryFtlDevice,
          stderrText: 'PERMISSION_DENIED: storage.objects.create',
        ),
        isNull,
      );
      expect(
        fallbackDeviceAfterRejection(
          device: fallbackFtlDevice,
          stderrText: 'model rango version 36 was not found',
        ),
        isNull,
      );
      expect(
        fallbackDeviceAfterRejection(
          device: primaryFtlDevice,
          stderrText: "'yogi' is not a valid model",
        ),
        fallbackFtlDevice,
      );
      expect(
        fallbackDeviceAfterRejection(
          device: primaryFtlDevice,
          stderrText: 'version 37 is not supported',
        ),
        fallbackFtlDevice,
      );
      expect(
        fallbackDeviceAfterRejection(
          device: primaryFtlDevice,
          stderrText: "VersionNotFoundError: '37' is not a valid OS version",
        ),
        fallbackFtlDevice,
      );
      expect(
        fallbackDeviceAfterRejection(
          device: primaryFtlDevice,
          stderrText: 'request failed',
          exitCode: 18,
        ),
        fallbackFtlDevice,
      );
      expect(
        fallbackDeviceAfterRejection(
          device: primaryFtlDevice,
          stderrText: 'DEADLINE_EXCEEDED while uploading results',
          exitCode: 1,
        ),
        isNull,
      );
    },
  );

  test('PATH is searched before a fallback install path', () {
    final found = firstExistingExecutable(
      name: 'gcloud',
      pathSegments: ['/usr/bin', '/custom/bin'],
      extraCandidates: ['/home/google-cloud-sdk/bin/gcloud'],
      exists: (path) =>
          path == '/usr/bin/gcloud' ||
          path == '/home/google-cloud-sdk/bin/gcloud',
    );
    expect(found, '/usr/bin/gcloud');

    final fallback = firstExistingExecutable(
      name: 'patrol',
      pathSegments: ['/usr/bin'],
      extraCandidates: ['/home/.pub-cache/bin/patrol'],
      exists: (path) => path == '/home/.pub-cache/bin/patrol',
    );
    expect(fallback, '/home/.pub-cache/bin/patrol');

    final relative = firstExistingExecutable(
      name: 'patrol',
      pathSegments: ['./bin'],
      extraCandidates: const ['/opt/homebrew/bin/patrol'],
      currentDirectory: '/repo',
      exists: (path) => path == './bin/patrol',
    );
    expect(relative, '/repo/bin/patrol');

    final preservedParent = firstExistingExecutable(
      name: 'patrol',
      pathSegments: ['..'],
      currentDirectory: '/repo/link',
      exists: (path) => path == '../patrol',
    );
    expect(preservedParent, '/repo/link/../patrol');

    final executable = firstExistingExecutable(
      name: 'gcloud',
      pathSegments: ['/usr/bin', '/custom/bin'],
      exists: (path) => path.endsWith('/gcloud'),
      isExecutable: (path) => path == '/custom/bin/gcloud',
    );
    expect(executable, '/custom/bin/gcloud');
  });

  test('gcloud older than 417 is refused', () {
    expect(gcloudMeetsMinimum('Google Cloud SDK 416.0.1'), isFalse);
    expect(gcloudMeetsMinimum('Google Cloud SDK 417.0.0'), isTrue);
    expect(gcloudMeetsMinimum('Google Cloud SDK 550.1.0'), isTrue);
  });

  test(
    'Developer Device Platform is a separate backend and does not run yet',
    () {
      final backend = backendByName('developer-device-platform');
      expect(backend.name, 'developer-device-platform');
      expect(
        () => backend.runArguments(
          const DeviceFarmRequest(
            appApkPath: 'app.apk',
            testApkPath: 'test.apk',
            projectId: 'neutral-demo',
            device: primaryFtlDevice,
            timeout: defaultFtlTimeout,
          ),
        ),
        throwsA(
          isA<UnsupportedError>().having(
            (error) => error.message,
            'message',
            allOf(contains('2027-09-30'), contains('device-run')),
          ),
        ),
      );
    },
  );

  test('patrol build android targets the home smoke', () {
    expect(patrolBuildAndroidArgs(target: defaultFtlTarget), [
      'build',
      'android',
      '--target',
      'integration_test/home_smoke_test.dart',
    ]);
  });
}
