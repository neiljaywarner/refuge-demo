Feature: Cedar Hollow tee sheet
  Scenario: Guest sees the live Saturday tee sheet
    Given the golf club demo is running
    Then I see {'Cedar Hollow Golf Club'}
    And I see {'Live: shared with everyone'}
    And I see id {'golf_app_title'}
    And I see {'Sign up'}

  Scenario: Guest signs up for an open tee time
    Given the golf club demo is running
    When I tap id {'golf_signup_cedar-0750'}
    Then I see {'Signed up'}

  Scenario: Offline tee sheet offers Retry
    Given the golf club demo is offline
    Then I see {"Can't reach the tee sheet"}
    And I see id {'golf_offline_card'}
    When the golf club demo comes back online
    And I tap {'Retry'}
    Then I see {'Live: shared with everyone'}
    And I see {'7:50 AM'}
