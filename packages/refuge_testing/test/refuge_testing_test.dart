import 'package:refuge_testing/refuge_testing.dart';
import 'package:test/test.dart';

void main() {
  test('published contract matches frozen baseline', () {
    expect(RefugeSemantics.published, refugeSemanticsContractBaseline);
  });

  test('TenantPack.forSlug resolves belong and bema', () {
    expect(TenantPack.forSlug('belong').slug, 'belong');
    expect(TenantPack.forSlug('bema').displayName, 'Bema Study Group');
    expect(TenantPack.forSlug('unknown').slug, 'belong');
  });

  test('ensurePublished rejects unknown ids', () {
    expect(() => RefugeSemantics.ensurePublished('missing_widget'), throwsA(isA<ArgumentError>()));
  });
}
