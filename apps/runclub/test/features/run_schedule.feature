Feature: Lakeside Run Club schedule
  Scenario: Guest sees this week's group runs
    Given the run club demo is running
    Then I see {'Lakeside Run Club'}
    And I see {'Live: shared with everyone'}
    And I see id {'run_app_title'}
    And I see {'Tuesday 6:00 AM: Track Tuesday'}
    And I see {"I'm in"}

  Scenario: Guest RSVPs to a pace group
    Given the run club demo is running
    When I tap id {'run_rsvp_lakeside-tue-steady'}
    Then I see {'Going'}

  Scenario: Offline schedule offers Retry
    Given the run club demo is offline
    Then I see {"Can't reach the run schedule"}
    And I see id {'run_offline_card'}
    When the run club demo comes back online
    And I tap {'Retry'}
    Then I see {'Live: shared with everyone'}
    And I see {'Easy · 11:00+ /mi'}
