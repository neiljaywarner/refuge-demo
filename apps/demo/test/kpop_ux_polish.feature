Feature: K-pop club UX polish (Closes #247, Closes #248)

  Scenario: Dedicated K-pop host opens the club at / without a preset query string
    Given the demo is served from a host that starts with kpop
    When the demo shell loads at /
    Then I see "Starlight Listening Club"
    And the URL does not need "?preset=kpop-club"

  Scenario: Explicit preset query still overrides the host default
    Given the demo is served from a host that starts with kpop
    When the demo shell loads with "?preset=maker"
    Then I see "Northstar Maker Collective"

  Scenario: Listening Party time includes a local timezone label
    Given the K-pop club home is open
    Then the Listening Party schedule shows the viewer local timezone

  Scenario: Organizer preview is obvious on Home
    Given the K-pop club home is open
    When I switch Preview as to Organizer
    Then I see "Organizer preview"
    And I can switch back to Member

  Scenario: Listening Party feed uses finished sample GIF copy
    Given the K-pop club feed is open
    Then I do not see "Still sample frame"
    And I see a calm still-preview label
