import 'dart:convert';
import 'dart:io';

import 'package:refuge_core/refuge_core.dart';

const _outputPath = 'packages/refuge_core/generated/proposed_offer.json';

/// Writes or verifies deterministic [ProposedOffer] JSON for `refuge-salesdemo`.
Future<void> main(List<String> args) async {
  final checkOnly = args.contains('--check');
  final encoded = '${const JsonEncoder.withIndent('  ').convert(ProposedOffer.toJson())}\n';
  final file = File(_outputPath);

  if (checkOnly) {
    if (!await file.exists() || await file.readAsString() != encoded) {
      stderr.writeln(
        '$_outputPath is stale. Run: dart run packages/refuge_core/tool/export_proposed_offer.dart',
      );
      exitCode = 1;
      return;
    }
    stdout.writeln('$_outputPath matches ProposedOffer constants.');
    return;
  }

  await file.parent.create(recursive: true);
  await file.writeAsString(encoded);
  stdout.writeln('Wrote $_outputPath.');
}
