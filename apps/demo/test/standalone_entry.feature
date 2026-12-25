Feature: Host-driven standalone K-pop entry (Part of #212)

  Scenario: Dedicated standalone host opens the K-pop community without developer chrome
    Given the demo is served from a host that starts with the generic standalone prefix
    When the demo shell loads
    Then I see "Starlight Listening Club"
    And I do not see the preset picker
    And I do not see preset preview or sample-data debug banners

  Scenario: Standard demo hosts keep the preset picker and query-param behavior
    Given the demo is served from a non-matching host
    When the demo shell loads
    Then I see the preset picker
    And "?preset=kpop-club" still opens "Starlight Listening Club"
