import 'dart:io';

/// Enforces a non-decreasing LCOV line-coverage ratchet without a rigid 100% gate.
///
/// Usage:
///   dart run tool/check_coverage_ratchet.dart \
///     --lcov apps/demo/coverage/lcov.info \
///     --baseline .coverage_baseline
///
/// Generated files (`*.g.dart`, `*.freezed.dart`) and thin `main.dart`
/// entrypoints are excluded from line counts per ADR-007.
void main(List<String> args) {
  final lcovPath = _readArg(args, '--lcov') ?? 'coverage/lcov.info';
  final baselinePath = _readArg(args, '--baseline') ?? '.coverage_baseline';

  final lcovFile = File(lcovPath);
  if (!lcovFile.existsSync()) {
    stderr.writeln('ERROR: LCOV file not found at $lcovPath');
    exit(1);
  }

  final baselineFile = File(baselinePath);
  if (!baselineFile.existsSync()) {
    stderr.writeln('ERROR: Baseline file not found at $baselinePath');
    exit(1);
  }

  final baseline = double.tryParse(baselineFile.readAsStringSync().trim());
  if (baseline == null) {
    stderr.writeln('ERROR: Invalid numeric baseline in $baselinePath');
    exit(1);
  }

  final stats = _parseLcov(lcovFile.readAsLinesSync());
  if (stats.totalLines == 0) {
    stderr.writeln('ERROR: No measurable Dart lines found in $lcovPath');
    exit(1);
  }

  final pct = (stats.hitLines / stats.totalLines) * 100.0;
  stdout.writeln(
    'Coverage Ratchet: ${pct.toStringAsFixed(2)}% '
    '(${stats.hitLines}/${stats.totalLines} lines) vs baseline '
    '${baseline.toStringAsFixed(2)}%',
  );

  if (pct + 1e-9 < baseline) {
    stderr.writeln(
      'FAIL: Coverage ${pct.toStringAsFixed(2)}% dropped below ratchet '
      'baseline ${baseline.toStringAsFixed(2)}%.',
    );
    exit(1);
  }
}

String? _readArg(List<String> args, String flag) {
  final idx = args.indexOf(flag);
  if (idx == -1 || idx + 1 >= args.length) return null;
  return args[idx + 1];
}

({int totalLines, int hitLines}) _parseLcov(List<String> lines) {
  var total = 0;
  var hit = 0;
  var includeCurrent = true;

  for (final raw in lines) {
    final line = raw.trim();
    if (line.startsWith('SF:')) {
      final path = line.substring(3);
      includeCurrent = !_isExcluded(path);
    } else if (includeCurrent && line.startsWith('LF:')) {
      total += int.tryParse(line.substring(3)) ?? 0;
    } else if (includeCurrent && line.startsWith('LH:')) {
      hit += int.tryParse(line.substring(3)) ?? 0;
    }
  }
  return (totalLines: total, hitLines: hit);
}

bool _isExcluded(String path) {
  return path.endsWith('.g.dart') ||
      path.endsWith('.freezed.dart') ||
      path.endsWith('.gr.dart') ||
      path.endsWith('/main.dart') ||
      path == 'lib/main.dart' ||
      path.contains('/generated/');
}
