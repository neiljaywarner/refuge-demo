Feature: Neutral demo home
  Scenario: Shell shows the maker collective
    Given the demo flavor is neutral
    When the home shell loads
    Then I see "Northstar Maker Collective"

  Scenario: Feed shows a placeholder post
    Given the demo flavor is neutral
    When I open the feed
    Then I see "Quiet workspace setup for weekend electronics projects"

  Scenario: Profile shows a placeholder member
    Given the demo flavor is neutral
    When I open the profile
    Then I see "Maya Chen"
