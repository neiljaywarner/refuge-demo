Feature: Demo shell journeys
  Scenario: Visitor reads the featured Show & Tell post
    Given the demo flavor is neutral
    When the home shell loads
    Then I see "Northstar Maker Collective"
    And I see "Show & Tell"
    And I see "Quiet workspace setup for weekend electronics projects"
    When I open that post
    Then I see "Maya Chen"
    And I see "@maya_builds"
    When I go back and open "Saturday Maker Show & Tell"
    Then I see "Video calls are not in this demo yet."

  Scenario: Visitor walks the feed and the profile
    Given the home shell is loaded
    When I open the feed
    Then I see "Workshop Notes"
    And I see "Checklist for organizing shared shop benches"
    When I open the profile
    Then I see "Maya Chen"
    And I see "Alex Rivera"
    When I open home
    Then I see "Share a note in Show & Tell"

  Scenario: Visitor posts a Show & Tell note and keeps it after reload
    Given the demo flavor is neutral
    When I write "Weekend CNC enclosure test fit" in Show & Tell
    And I post the update
    Then I see "Weekend CNC enclosure test fit"
    And I see "Quiet workspace setup for weekend electronics projects"
    When I reload the demo shell
    Then I still see both notes
