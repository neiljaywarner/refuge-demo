import 'dart:convert';
import 'dart:io';

import 'ollama_triage_support.dart';

const _usage = '''
Usage: dart run tool/ollama_triage.dart [options]

Options:
  --task <kind>     code (devstral) | triage (gemma3:27b) |
                    compress (qwen2.5-coder:7b) (default: triage)
  --model <tag>     Override the default local Ollama model tag
  --prompt <text>   Prompt text to send to local Ollama
  --input <file>    Optional file whose contents are appended to the prompt
  --host <url>      Loopback-only Ollama base URL
                    (default: http://127.0.0.1:11434)
  --help, -h        Show this usage message
''';

/// Routes bounded local triage, log compression, or test-draft prompts to loopback Ollama (`#174`).
Future<void> main(List<String> args) async {
  if (args.contains('--help') || args.contains('-h')) {
    stdout.write(_usage);
    return;
  }

  final hasExplicitPrompt = args.contains('--prompt') || args.contains('--input');
  final hasPipedStdin = !stdin.hasTerminal;
  if (args.isEmpty && !hasPipedStdin) {
    stdout.write(_usage);
    return;
  }

  String? stdinFallback;
  if (!hasExplicitPrompt && hasPipedStdin) {
    stdinFallback = await utf8.decoder.bind(stdin).join();
  }

  try {
    final options = OllamaTriageOptions.fromArgs(args, stdinFallback: stdinFallback);
    final output = await runOllamaGenerate(options);
    stdout.writeln(output);
  } on OllamaTriageException catch (error) {
    stderr.writeln('Error: ${error.message}');
    exitCode = 64;
  } on SocketException catch (error) {
    stderr.writeln(
      'Error: Could not connect to local Ollama (${error.message}). '
      'Start Ollama locally on http://127.0.0.1:11434 and retry.',
    );
    exitCode = 69;
  }
}
