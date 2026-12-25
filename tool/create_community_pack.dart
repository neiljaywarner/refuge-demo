import 'dart:io';

import 'community_pack_support.dart';

const _usage = '''
Usage: dart run tool/create_community_pack.dart
         --slug <kebab-slug> --name "<Community Name>" [options]

Options:
  --slug <slug>        Lowercase kebab-case tenant slug (required)
  --name <name>        Human-readable community name (required)
  --palette <palette>  Preset: calm-teal | lakeside-blue | fairway-green |
                       warm-slate | monastic-dark, or "#RRGGBB,#RRGGBB"
                       primary,surface pair (default: calm-teal)
  --rhythm <kind>      study_episode | pace_schedule | tee_sheet | watch_party
                       (default: study_episode)
  --out <path>         Destination template.json path
                       (default: tenants/<slug>/template.json)
  --stdout             Print generated JSON to stdout instead of writing a file
  --help, -h           Show this usage message
''';

/// Generates a schema-valid, WCAG-checked, zero-leak tenant `template.json` (`#167`, `#159`).
Future<void> main(List<String> args) async {
  if (args.isEmpty || args.contains('--help') || args.contains('-h')) {
    stdout.write(_usage);
    return;
  }

  try {
    final options = CommunityPackOptions.fromArgs(args);
    final result = generateCommunityPack(options);

    if (options.writeToStdout) {
      stdout.write(result.formattedJson);
      return;
    }

    final targetPath = options.outputPath ?? 'tenants/${options.slug}/template.json';
    final file = File(targetPath);
    await file.parent.create(recursive: true);
    await file.writeAsString(result.formattedJson);
    stdout.writeln(
      'Created $targetPath '
      '(WCAG contrast ${result.contrastRatio.toStringAsFixed(2)}:1 >= '
      '${minWcagContrastRatio.toStringAsFixed(1)}:1, zero cross-tenant leaks).',
    );
  } on CommunityPackValidationException catch (error) {
    stderr.writeln('Error: ${error.message}');
    exitCode = 64;
  }
}
