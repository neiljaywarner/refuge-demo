Feature: Cross-tenant isolation across Serverpod containers, PowerSync batch writes, and Postgres roles

  Scenario: Separate tenant seeds never leak Tenant A brand strings into Tenant B
    Given Tenant A runs with flavor "demo" and Tenant B runs with flavor "bemademo"
    When GET /api/v1/snapshot is queried on both tenants
    Then Tenant A serves "Northstar Maker Collective" in "Show & Tell"
    And Tenant B serves "Study Group Demo" with zero Tenant A brand strings

  Scenario: PowerSync batch upload stays isolated per tenant even on colliding row ids
    Given Tenant A uploads a PUT entry for table "demo_posts" and id "iso-shared-post-1" via POST /api/v1/sync/batch
    Then Tenant A /api/v1/snapshot includes that post and Tenant B does not
    When Tenant A re-uploads the identical PUT entry via POST /api/v1/sync/batch
    Then Tenant A still has one row for id "iso-shared-post-1"
    When Tenant B uploads a PUT entry with the same id "iso-shared-post-1" via POST /api/v1/sync/batch
    Then Tenant B sees only its own post body and Tenant A remains unchanged

  Scenario: Invalid tables or deletes stay validated and isolated
    When Tenant A sends a disallowed table "demo_personas" to POST /api/v1/sync/batch
    Then the server rejects the batch with HTTP 400
    When Tenant B deletes id "iso-shared-post-1" via POST /api/v1/sync/batch
    Then Tenant B no longer sees id "iso-shared-post-1" while Tenant A keeps its row

  Scenario: Postgres roles and PowerSync replication publications enforce strict DB boundaries
    Given least-privilege roles refuge_demo_user, bema_demo_user, and powersync_role exist
    Then refuge_demo_user and bema_demo_user cannot connect to each other or powersync_storage
    And powersync_role cannot connect to bema_demo and bema_demo has zero powersync publications
