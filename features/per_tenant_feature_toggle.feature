Feature: Per-tenant feature toggles enforced across UI, server, and sync streams

  Scenario: Tenant config toggles features per tenant without code changes
    Given Tenant A has clubs and direct messages enabled
    And Tenant B has clubs and direct messages disabled and courses enabled
    When GET /status and GET /api/v1/snapshot are fetched
    Then Tenant B syncTables omits club_slots, club_signups, and demo_direct_messages
    And GET /api/v1/clubs/golf/slots returns HTTP 403 {"error":"feature_disabled","feature":"clubs"} on Tenant B
    And the demo UI hides Direct Messages and Calls when disabled in tenant config

  Scenario: Flipping TENANT_FEATURES config changes HTTP gates and syncTables without code changes
    Given TENANT_FEATURES overrides the tenant default flags
    Then POST /api/v1/sync/batch returns HTTP 403 {"error":"feature_disabled"} for disabled module tables
    And syncTables updates to reflect only enabled modules
