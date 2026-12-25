import 'package:test/test.dart';

import '../tool/forgejo_pub_support.dart';

void main() {
  const base = 'http://127.0.0.1:3000/api/packages/refuge/pub';

  test('explicit duplicate text is idempotent even before a registry read', () {
    expect(
      forgejoFailureIsIdempotentDuplicate(
        'HTTP 409 version already exists',
        versionAlreadyListed: false,
      ),
      isTrue,
    );
    expect(forgejoOutputSaysDuplicate('Failed to upload the package.'), isFalse);
  });

  test('a generic upload failure is not a duplicate when the version is absent', () {
    expect(
      forgejoFailureIsIdempotentDuplicate(
        'Failed to upload the package.\nCommand: dart pub publish --force',
        versionAlreadyListed: false,
      ),
      isFalse,
    );
  });

  test('a generic upload failure is idempotent when the version is already listed', () {
    expect(
      forgejoFailureIsIdempotentDuplicate(
        'Publishing refuge_core 0.1.0\nFailed to upload the package.',
        versionAlreadyListed: true,
      ),
      isTrue,
    );
  });

  test('package version URL follows the pub protocol under the hosted base', () {
    expect(
      forgejoPackageVersionUri('$base/', 'refuge_core', '0.1.0'),
      Uri.parse('$base/api/packages/refuge_core/versions/0.1.0'),
    );
    expect(forgejoPackageMetadataUri(base, 'refuge_ui'), Uri.parse('$base/api/packages/refuge_ui'));
  });

  test('pubspec identity reads name and version', () {
    final identity = readPubspecIdentity('name: refuge_core\nversion: "0.1.0"\n');
    expect(identity.name, 'refuge_core');
    expect(identity.version, '0.1.0');
  });

  test('rewrite inserts publish_to, drops workspace resolution, and hosts refuge_core', () {
    const raw = '''
name: refuge_ui
resolution: workspace
environment:
  sdk: ^3.11.0
dependencies:
  refuge_core:
    path: ../refuge_core
''';
    final rewritten = rewritePubspecForPublish(raw, baseUrl: base);
    expect(rewritten, contains('publish_to: $base'));
    expect(rewritten, isNot(contains('resolution:')));
    expect(rewritten, contains('hosted: $base'));
    expect(rewritten, isNot(contains('path:')));
  });

  test('rewrite preserves top-level version immediately after path-based refuge_core', () {
    const raw = '''
name: refuge_ui
dependencies:
  refuge_core:
    path: ../refuge_core
version: 0.2.0
''';
    final rewritten = rewritePubspecForPublish(raw, baseUrl: base);
    expect(rewritten, contains('\nversion: 0.2.0\n'));
    expect(rewritten, contains('    hosted: $base\n    version: ^0.2.0\n'));
    expect(rewritten, isNot(contains('path:')));
  });

  test('rewrite replaces an existing publish_to', () {
    const raw = '''
name: refuge_core
publish_to: none
version: 0.1.0
''';
    final rewritten = rewritePubspecForPublish(raw, baseUrl: base);
    expect(rewritten, contains('publish_to: $base'));
    expect(rewritten, isNot(contains('publish_to: none')));
  });
}
