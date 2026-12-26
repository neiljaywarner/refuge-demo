Feature: K-pop Starlight sprint (Part of #212)

  Scenario: Mood chips on the organizer spotlight are interactive
    Given the demo URL includes "?preset=kpop-club"
    When I tap the "Cozy" mood chip
    Then the "Cozy" chip is selected
    And the check-in count updates cleanly
    When I tap the selected "Cozy" chip again
    Then the "Cozy" chip is no longer selected

  Scenario: Compact Attach Media playing text never overlaps the Pause GIF pill
    Given the demo URL includes "?preset=kpop-club" on a 390x844 viewport
    When I open Attach Media and play a compact GIF tile
    Then "Playing calm sample loop" does not overlap "Pause GIF"
    And the same non-overlap holds on a desktop viewport

  Scenario: Starlight K-pop preset shows the twilight banner, space tints, countdown, and spoiler toggle
    Given the demo URL includes "?preset=kpop-club"
    When the demo shell loads
    Then I see the Starlight twilight banner with Invite-Only and Member pills
    And header text on the dark indigo banner uses light pearl contrast
    And Member and Organizer role chips keep WCAG AA contrast in both selected states
    When I switch View as to Organizer
    Then the banner role pill reads Organizer
    When I switch View as back to Member
    And I see distinct space accents for Announcements, Comeback Lounge, Listening Party, and Fan Art
    And I see the Comeback Countdown chip inside the organizer spotlight
    And Hide Spoilers blurs a spoiler-tagged post until I tap to reveal

  Scenario: Hide Spoilers author-line tap keeps the spoiler guard (Part of #237)
    Given the demo URL includes "?preset=kpop-club"
    And Hide Spoilers is enabled
    When I tap the author line on a spoiler-tagged post
    Then the spoiler title and body stay hidden
    When I tap to reveal the spoiler
    Then the spoiler title and body become visible

  Scenario: Music-club Listening Party card renders a tracklist and accepts a timestamped fan note
    Given the demo URL includes "?preset=kpop-club"
    When I add a timestamped fan note on the Listening Party and Tracklist Notes card
    Then the tracklist stays visible
    And the new fan note appears with its timestamp

  Scenario: Shared Refuge demo preview reports a post into the Organizer Queue
    Given the demo URL includes "?preset=kpop-club" in Member view
    Then I see "DM Guardrails: Organizer-Approved Only" labeled as a demo preview
    When I tap Report Post on a feed card
    And I switch View as to Organizer
    Then the Organizer Queue shows the reported post
    And I can dismiss or hide that reported post
