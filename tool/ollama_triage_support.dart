import 'dart:convert';
import 'dart:io';

/// Supported local Ollama task routes verified on Apple Silicon (`#174`).
enum OllamaTaskKind {
  /// First-draft unit/widget/Patrol tests or small bounded Dart refactors.
  codeDraft('code', 'devstral', 'Draft clean, minimal Dart/Flutter code or tests.'),

  /// CI/Patrol/Maestro log compression, review-nit triage, and status summaries.
  triage('triage', 'gemma3:27b', 'Summarize findings cleanly into crisp action items.'),

  /// Fast log compression when RAM is constrained.
  compress(
    'compress',
    'qwen2.5-coder:7b',
    'Compress verbose tool logs into concise bullet points.',
  );

  /// Creates an [OllamaTaskKind].
  const OllamaTaskKind(this.cliValue, this.defaultModel, this.systemHint);

  /// CLI `--task` value.
  final String cliValue;

  /// Recommended local Ollama model tag for this task kind.
  final String defaultModel;

  /// Concise system instruction guiding the local model.
  final String systemHint;

  /// Parses [raw] into an [OllamaTaskKind] or throws [OllamaTriageException].
  static OllamaTaskKind parse(String raw) {
    final normalized = raw.trim().toLowerCase();
    for (final kind in OllamaTaskKind.values) {
      if (kind.cliValue == normalized) return kind;
    }
    throw OllamaTriageException(
      'Unsupported --task "$raw". Expected one of: '
      '${OllamaTaskKind.values.map((k) => k.cliValue).join(', ')}.',
    );
  }
}

/// Thrown when Ollama CLI arguments, host safety checks, or HTTP responses fail.
final class OllamaTriageException implements Exception {
  /// Creates an [OllamaTriageException] with [message].
  const OllamaTriageException(this.message);

  /// Human-readable diagnostic message.
  final String message;

  @override
  String toString() => message;
}

/// Validated CLI configuration for `tool/ollama_triage.dart` (`#174`).
final class OllamaTriageOptions {
  /// Creates validated [OllamaTriageOptions].
  const OllamaTriageOptions({
    required this.task,
    required this.model,
    required this.prompt,
    required this.baseUri,
  });

  /// Default loopback-only Ollama base URL.
  static final Uri defaultBaseUri = .parse('http://127.0.0.1:11434');

  /// Parses `--task`, `--model`, `--prompt`, `--input`, and `--host` CLI arguments.
  factory OllamaTriageOptions.fromArgs(List<String> args, {String? stdinFallback}) {
    var task = OllamaTaskKind.triage;
    String? modelOverride;
    String? prompt;
    String? inputPath;
    var baseUri = defaultBaseUri;

    for (var i = 0; i < args.length; i++) {
      final arg = args[i];
      if (arg == '--task' ||
          arg == '--model' ||
          arg == '--prompt' ||
          arg == '--input' ||
          arg == '--host') {
        if (i + 1 >= args.length) {
          throw OllamaTriageException('Missing value after "$arg".');
        }
        final value = args[++i].trim();
        switch (arg) {
          case '--task':
            task = .parse(value);
          case '--model':
            modelOverride = value;
          case '--prompt':
            prompt = value;
          case '--input':
            inputPath = value;
          case '--host':
            baseUri = _parseLoopbackBaseUri(value);
        }
        continue;
      }
      throw OllamaTriageException('Unknown argument "$arg".');
    }

    var resolvedPrompt = prompt ?? '';
    if (inputPath != null && inputPath.isNotEmpty) {
      final file = File(inputPath);
      if (!file.existsSync()) {
        throw OllamaTriageException('Input file not found: "$inputPath".');
      }
      final fileContent = file.readAsStringSync().trim();
      resolvedPrompt = resolvedPrompt.isEmpty ? fileContent : '$resolvedPrompt\n\n$fileContent';
    } else if (resolvedPrompt.isEmpty && stdinFallback != null) {
      resolvedPrompt = stdinFallback.trim();
    }

    if (resolvedPrompt.isEmpty) {
      throw const OllamaTriageException(
        'Provide a non-empty prompt via --prompt, --input <file>, or stdin.',
      );
    }

    final secretViolations = findPromptSecretViolations(resolvedPrompt);
    if (secretViolations.isNotEmpty) {
      throw OllamaTriageException(
        'Prompt guard rejected potential secret material: ${secretViolations.join(', ')}.',
      );
    }

    final model = (modelOverride != null && modelOverride.isNotEmpty)
        ? modelOverride
        : task.defaultModel;
    return .new(task: task, model: model, prompt: resolvedPrompt, baseUri: baseUri);
  }

  /// Selected task route (`code`, `triage`, or `compress`).
  final OllamaTaskKind task;

  /// Resolved Ollama model tag.
  final String model;

  /// Validated prompt text sent to the local loopback Ollama API.
  final String prompt;

  /// Loopback-only Ollama server URI.
  final Uri baseUri;
}

Uri _parseLoopbackBaseUri(String raw) {
  final parsed = Uri.tryParse(raw);
  if (parsed == null || (parsed.scheme != 'http' && parsed.scheme != 'https')) {
    throw OllamaTriageException('Invalid --host "$raw". Expected http://127.0.0.1:11434.');
  }
  final host = parsed.host.toLowerCase();
  if (host != 'localhost' && host != '127.0.0.1' && host != '::1') {
    throw OllamaTriageException(
      'Refusing non-loopback Ollama host "$host". '
      'Only localhost / 127.0.0.1 / ::1 are allowed.',
    );
  }
  return parsed;
}

final List<({String label, RegExp pattern})> _secretPromptRules = [
  (label: 'private key block', pattern: .new(r'BEGIN\s+[A-Z ]*PRIVATE\s+KEY')),
  (label: 'Stripe/webhook live secret', pattern: .new(r'\b(?:sk_live_|whsec_)[A-Za-z0-9_]+')),
  (label: 'GitHub token prefix', pattern: .new(r'\b(?:ghp|github_pat)_[A-Za-z0-9_]{12,}')),
  (label: 'AWS access key id', pattern: .new(r'\bAKIA[0-9A-Z]{16}\b')),
];

/// Returns any secret-like token categories found in [prompt] before sending to Ollama (`#174`).
List<String> findPromptSecretViolations(String prompt) => [
  for (final rule in _secretPromptRules)
    if (rule.pattern.hasMatch(prompt)) rule.label,
];

/// Builds the JSON request body for Ollama's `/api/generate` endpoint.
Map<String, Object?> buildOllamaGenerateRequest(OllamaTriageOptions options) => {
  'model': options.model,
  'system': options.task.systemHint,
  'prompt': options.prompt,
  'stream': false,
};

/// Parses the response text from Ollama's `/api/generate` JSON payload.
String parseOllamaGenerateResponse(String rawBody) {
  final Object? decoded;
  try {
    decoded = jsonDecode(rawBody);
  } on FormatException {
    throw const OllamaTriageException('Ollama returned invalid JSON.');
  }
  if (decoded is! Map<String, dynamic>) {
    throw const OllamaTriageException('Ollama response must be a JSON object.');
  }
  final error = decoded['error'];
  if (error is String && error.trim().isNotEmpty) {
    throw OllamaTriageException('Ollama error: ${error.trim()}');
  }
  final response = decoded['response'];
  if (response is! String) {
    throw const OllamaTriageException('Ollama response is missing string "response" field.');
  }
  return response.trim();
}

/// Sends [options] to the local loopback Ollama `/api/generate` endpoint using `dart:io`.
Future<String> runOllamaGenerate(
  OllamaTriageOptions options, {
  HttpClient? httpClient,
  Duration timeout = const .new(minutes: 3),
}) async {
  final ownsClient = httpClient == null;
  final client = httpClient ?? HttpClient();
  // Never route loopback prompts through ambient http_proxy environment variables.
  client.findProxy = (_) => 'DIRECT';
  try {
    final uri = options.baseUri.resolve('/api/generate');
    final request = await client.postUrl(uri).timeout(timeout);
    request.headers.contentType = .json;
    request.write(jsonEncode(buildOllamaGenerateRequest(options)));
    final response = await request.close().timeout(timeout);
    final body = await response.transform(utf8.decoder).join().timeout(timeout);
    if (response.statusCode != HttpStatus.ok) {
      final detail = body.trim().isEmpty ? 'request failed' : body.trim();
      throw OllamaTriageException('Ollama HTTP ${response.statusCode}: $detail');
    }
    return parseOllamaGenerateResponse(body);
  } finally {
    if (ownsClient) client.close(force: true);
  }
}
