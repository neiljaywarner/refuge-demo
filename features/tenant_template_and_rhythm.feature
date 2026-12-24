Feature: Tenant-neutral template loader and rolling weekly rhythm
  In order to spin up any community tenant from a declarative pack without hard-coded flavors
  As a Refuge platform consumer
  I want refuge_core to validate tenant_template.schema.json packs, resolve spaces, and roll weekly rhythm dates forward automatically

  Scenario: Loading a valid tenant template orders categories and excludes archived spaces by default
    Given a schema-version-1 tenant template JSON with pinned, unpinned, and archived spaces
    When TenantTemplate.fromJson parses and applies the template
    Then categories are ordered by position ascending
    And active spaces place pinned spaces first followed by position ascending
    And archived spaces are omitted unless includeArchived is true

  Scenario: Rolling weekly rhythm dates always resolve to the upcoming weekly session
    Given a weekly_rhythm block scheduled for Thursday at 19:30 UTC with provenance id "system:rhythm:weekly-01"
    When nextSessionUtc is evaluated before, at, and after Thursday 19:30 UTC
    Then timestamps strictly before 19:30 UTC resolve to the same Thursday at 19:30 UTC
    And timestamps at or after 19:30 UTC roll forward to next Thursday at 19:30 UTC

  Scenario: Pure-Dart tenant template and rhythm modules remain 100% free of tenant brand leaks
    Given the source files tenant_template.dart and weekly_rhythm.dart in packages/refuge_core/lib/src
    When scanned against the banned tenant and trademark word list
    Then zero banned strings appear anywhere in those library files
