Feature: Query-param vertical preset preview (#171)

  Scenario: Opening the demo with ?preset=study-group loads the study rhythm card and honest banner
    Given the demo URL includes "?preset=study-group"
    When the demo shell loads
    Then I see "Text & Context Study Group"
    And I see the honest banner "Sample data, saved in this browser only."
    And I see the weekly rhythm card "Session 4: Listening Together"

  Scenario: Opening the demo with ?preset=run-club loads pace groups and RSVP toggle
    Given the demo URL includes "?preset=run-club"
    When the demo shell loads
    Then I see "Lakeside Run Club"
    And I see the weekly rhythm card "Saturday Lakefront 5K & 10K"
    And I can toggle "RSVP Going" to "Going"

  Scenario: Opening the demo with ?preset=golf-league shows tee-sheet slots with full slot disabled
    Given the demo URL includes "?preset=golf-league"
    When the demo shell loads
    Then I see "Meadowbrook Golf League"
    And I see the weekly rhythm card "Sunday Morning 9-Hole League"
    And I see "08:20 · Full"

  Scenario: Visitor writes stay isolated per preset key in DemoLocalStore
    Given a shared DemoLocalStore
    When I post a note under "run-club" and switch to "golf-league"
    Then the "run-club" note does not appear in "golf-league"
    And switching back to "run-club" restores the saved note
