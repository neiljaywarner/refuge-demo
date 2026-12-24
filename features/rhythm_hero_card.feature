Feature: RhythmHeroCard weekly gathering hero card (#158)
  As a community organizer or member
  I want a calm, responsive RhythmHeroCard pinned above the community feed
  So that I can see this week's gathering, study links, or capped slots on desktop and mobile

  Scenario: Study episode renders links, rolling next session, and 1-tap call slot
    Given a WeeklyRhythmConfig of kind study_episode with two links and a call room
    When RhythmHeroCard renders on a 1280px desktop viewport
    Then the title, next UTC session, both study links, RSVP button, and Join Call button are visible
    And tapping Join Call invokes the call callback

  Scenario: Pace schedule and capped tee-sheet slots disable full slots on 360px mobile
    Given a WeeklyRhythmConfig of kind tee_sheet with an open slot and a full slot
    When RhythmHeroCard renders on a 360px mobile viewport at 2.0x text scale
    Then there is zero layout overflow
    And tapping the open slot selects it while the full slot is disabled
