Feature: Cedar Hollow tee sheet
  Scenario: Sheet shows the Saturday tee times
    Given the demo server has Cedar Hollow slots
    When the tee sheet loads
    Then I see "Cedar Hollow Golf Club"
    And I see "7:50 AM"
    And I see "real shared data"

  Scenario: A guest can take an open tee time
    Given 7:50 AM has room
    When I sign up for 7:50 AM
    Then I see "Signed up"
    And I see "Guest Birch"

  Scenario: A full tee time tells the guest it just filled up
    Given the server rejects the signup as full
    When I sign up for 7:50 AM
    Then I see "That tee time just filled up."

  Scenario: Cancel gives the spot back
    Given I am signed up for 7:50 AM
    When I cancel that tee time
    Then I see "Sign up"
