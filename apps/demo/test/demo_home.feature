Feature: Neutral demo home
  Scenario: Shell shows the maker collective
    Given the demo flavor is neutral
    When the home shell loads
    Then I see "Northstar Maker Collective"

  Scenario: Home shows a space and a post
    Given the demo flavor is neutral
    When the home shell loads
    Then I see the space "Show & Tell"
    And I see "Quiet workspace setup for weekend electronics projects"

  Scenario: Home shows two spaces and three seeded people on first paint
    Given the demo flavor is neutral
    When the home shell loads
    Then I see the space "Show & Tell"
    And I see the space "Workshop Notes"
    And I see "Maya Chen"
    And I see "Alex Rivera"
    And I see "Priya Nair"

  Scenario: Feed shows a placeholder post
    Given the demo flavor is neutral
    When I open the feed
    Then I see "Quiet workspace setup for weekend electronics projects"

  Scenario: Profile shows a placeholder member
    Given the demo flavor is neutral
    When I open the profile
    Then I see "Maya Chen"

  Scenario: Visitor writes a post in Show & Tell and keeps it after reload
    Given the demo flavor is neutral
    When I write "Weekend CNC enclosure test fit" in "Show & Tell"
    And I reload the demo shell
    Then I see "Weekend CNC enclosure test fit"
    And I see "Quiet workspace setup for weekend electronics projects"

  Scenario: Visitor sends a direct message to a seeded person and keeps it after reload
    Given the demo flavor is neutral
    When I send a direct message to "Alex Rivera" saying "Can I borrow the laser jig on Saturday?"
    And I reload the demo shell
    Then I see "Can I borrow the laser jig on Saturday?"
