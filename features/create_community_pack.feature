Feature: Pure-Dart community pack generator with contrast and leak guards (#167, #159)

  Scenario: Generating a valid community pack produces schema-valid template.json
    Given valid flags "--slug", "--name", "--palette", and "--rhythm"
    When I run "dart run tool/create_community_pack.dart"
    Then it exits 0 and writes a schema-valid template.json matching tenant_template.schema.json

  Scenario: Low-contrast primary and surface colors are rejected before writing
    Given a custom palette whose WCAG contrast ratio is below 4.5:1
    When I run "dart run tool/create_community_pack.dart"
    Then it exits non-zero with a WCAG contrast diagnostic and writes no file

  Scenario: Cross-tenant brand or PII strings are rejected by the zero-leak guard
    Given a community name containing another tenant token or email address
    When I run "dart run tool/create_community_pack.dart"
    Then it exits non-zero with a cross-tenant leak diagnostic and writes no file
