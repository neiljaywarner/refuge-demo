Feature: Query-param vertical preset preview (#171, #160)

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

  Scenario: Opening the demo with ?preset=kpop-club shows calm comeback watch-party without trademarks
    Given the demo URL includes "?preset=kpop-club"
    When the demo shell loads
    Then I see "Starlight Listening Club"
    And I see the weekly rhythm card "Friday Comeback Listening Party"
    And I see zero real agency or artist trademarks

  Scenario: Opening ?preset=kpop-club shows the Listening Party / Comeback spotlight
    Given the demo URL includes "?preset=kpop-club"
    When the demo shell loads
    Then I see the organizer spotlight "Listening Party / Comeback Spotlight"
    And I see the organizer-pinned host note
    And maker, study-group, run-club, and golf-league do not show the K-pop spotlight card

  Scenario: Attaching a calm GIF in ?preset=kpop-club persists via PostMetadata.extra and respects reduced motion
    Given the demo URL includes "?preset=kpop-club"
    When I tap "Attach GIF" and pick "Cozy vinyl spin" from the Attach Media sheet
    And I submit the note
    Then the posted card renders a static-first CalmGifPreview
    And tapping the preview toggles playback unless reduced motion is enabled
    And the attachment metadata is saved in DemoLocalStore

  Scenario: Switching presets while Attach Media is open discards the stale pick
    Given the demo URL includes "?preset=kpop-club"
    And the Attach Media sheet is open
    When the active community preset changes before a pick returns
    And I pick "Cozy vinyl spin" from the stale sheet
    Then the composer does not keep that attachment
    And the pick is not saved under the newly selected preset

  Scenario: K-pop composer Post update stays tappable above the 390x844 bottom nav
    Given the demo URL includes "?preset=kpop-club" on a 390x844 viewport
    When the note composer grows to 2 lines
    Then "Post update" stays clear above the bottom navigation bar
    And "Post update" is tappable

  Scenario: A newly sent K-pop direct message clears the 390x844 bottom nav
    Given the demo URL includes "?preset=kpop-club" on a 390x844 viewport
    When I send a direct message
    Then the newly sent message stays clear above the bottom navigation bar

  Scenario: Visitor writes stay isolated per preset key in DemoLocalStore
    Given a shared DemoLocalStore
    When I post a note under "run-club" and switch to "golf-league"
    Then the "run-club" note does not appear in "golf-league"
    And switching back to "run-club" restores the saved note

  Scenario: Stale maker snapshot completion after preset round-trip cannot overwrite newer live data
    Given an in-flight maker snapshot request A
    When I switch away to "run-club" and return to "maker" starting request B
    And request B completes before request A
    Then request A is rejected by the generation guard
