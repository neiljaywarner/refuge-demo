import 'dart:io';

const _packages = ['refuge_core', 'refuge_ui', 'refuge_course_video', 'refuge_courses'];
const _expectedRegistry = 'https://pub.refugesite.com/api/packages/refuge/pub';
final _versionRegex = RegExp(r'^version:\s*(\S+)', multiLine: true);
final _publishToRegex = RegExp(r'''^publish_to:\s*['"]?([^'"\s]+)['"]?''', multiLine: true);

void main(List<String> args) {
  final dryRunOnly = args.contains('--dry-run-only');
  final rows = <String>[
    '| Order | Package | Version | Registry | Status |',
    '| :---: | --- | --- | --- | --- |',
  ];
  var allOk = true;

  for (var i = 0; i < _packages.length; i++) {
    final pkg = _packages[i];
    final file = File('packages/$pkg/pubspec.yaml');
    if (!file.existsSync()) {
      rows.add('| ${i + 1} | `$pkg` | - | - | FAIL (missing) |');
      allOk = false;
      continue;
    }

    final content = file.readAsStringSync();
    final version = _versionRegex.firstMatch(content)?.group(1) ?? '';
    final publishTo = _publishToRegex.firstMatch(content)?.group(1) ?? '';

    var status = 'OK';
    if (version.isEmpty) {
      status = 'FAIL (no version)';
      allOk = false;
    } else if (publishTo != _expectedRegistry) {
      status = 'FAIL (registry mismatch)';
      allOk = false;
    } else if (dryRunOnly) {
      final result = Process.runSync('dart', const [
        'pub',
        'publish',
        '--dry-run',
      ], workingDirectory: 'packages/$pkg');
      if (result.exitCode != 0) {
        status = 'FAIL (dry-run exit ${result.exitCode})';
        stderr.writeln(result.stderr);
        allOk = false;
      }
    }

    rows.add('| ${i + 1} | `$pkg` | `$version` | `$publishTo` | $status |');
  }

  for (final row in rows) {
    stdout.writeln(row);
  }

  if (allOk) {
    stdout.writeln('\nManual publish sequence (dry-run first, never print tokens):');
    for (final pkg in _packages) {
      stdout.writeln('  (cd packages/$pkg && dart pub publish --dry-run && dart pub publish)');
    }
  }
  exit(allOk ? 0 : 1);
}
