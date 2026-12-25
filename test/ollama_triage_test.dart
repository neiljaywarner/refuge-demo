import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

import '../tool/ollama_triage_support.dart';

void main() => group('tool/ollama_triage.dart support (#174)', () {
  test('routes task kinds to recommended local Apple Silicon models', () {
    final code = OllamaTriageOptions.fromArgs(['--task', 'code', '--prompt', 'Draft a test']);
    final triage = OllamaTriageOptions.fromArgs(['--task', 'triage', '--prompt', 'Triage nits']);
    final compress = OllamaTriageOptions.fromArgs(['--task', 'compress', '--prompt', 'Shrink log']);

    expect(code.model, 'devstral');
    expect(triage.model, 'gemma3:27b');
    expect(compress.model, 'qwen2.5-coder:7b');
    expect(code.baseUri.host, '127.0.0.1');
  });

  test(
    'rejects non-loopback hosts so local prompts never leave the machine',
    () => expect(
      () => OllamaTriageOptions.fromArgs([
        '--host',
        'https://example.com',
        '--prompt',
        'Summarize this log',
      ]),
      throwsA(
        isA<OllamaTriageException>().having((e) => e.message, 'message', contains('non-loopback')),
      ),
    ),
  );

  test('rejects secret-like tokens before sending prompts to Ollama', () {
    final syntheticKey = '${'sk'}_live_example123456';
    expect(
      () => OllamaTriageOptions.fromArgs(['--prompt', 'Debug token $syntheticKey']),
      throwsA(
        isA<OllamaTriageException>().having((e) => e.message, 'message', contains('Prompt guard')),
      ),
    );
  });

  test('accepts stdinFallback when no explicit prompt or input file is given', () {
    final options = OllamaTriageOptions.fromArgs([
      '--task',
      'compress',
    ], stdinFallback: '  Verbose failure output  \n');
    expect(options.task, OllamaTaskKind.compress);
    expect(options.prompt, 'Verbose failure output');
  });

  test('forces direct connections without proxy resolution and parses response', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));

    Map<String, dynamic>? receivedBody;
    String? receivedPath;
    server.listen((request) async {
      receivedPath = request.uri.path;
      receivedBody = jsonDecode(await utf8.decoder.bind(request).join()) as Map<String, dynamic>;
      request.response
        ..statusCode = HttpStatus.ok
        ..headers.contentType = .json
        ..write(jsonEncode({'response': '- Item 1: tighten semantics check\n'}));
      await request.response.close();
    });

    final client = HttpClient()..findProxy = (_) => 'PROXY 203.0.113.1:8080';
    addTearDown(() => client.close(force: true));

    final options = OllamaTriageOptions.fromArgs([
      '--task',
      'triage',
      '--host',
      'http://127.0.0.1:${server.port}',
      '--prompt',
      'Triage review output',
    ]);

    final result = await runOllamaGenerate(options, httpClient: client);
    expect(receivedPath, '/api/generate');
    expect(receivedBody?['model'], 'gemma3:27b');
    expect(receivedBody?['stream'], isFalse);
    expect(result, '- Item 1: tighten semantics check');
  });

  test(
    'parses Ollama error payloads cleanly',
    () => expect(
      () => parseOllamaGenerateResponse(jsonEncode({'error': 'model not found'})),
      throwsA(
        isA<OllamaTriageException>().having(
          (e) => e.message,
          'message',
          contains('model not found'),
        ),
      ),
    ),
  );
});
