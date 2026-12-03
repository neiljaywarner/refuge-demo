Feature: Cedar Hollow tee sheet

  Scenario: A guest signs up for an open tee time
    Given the tee sheet is {'open'}
    When I tap the {'signup-cedar-0750'} button
    Then I see {'Signed up'} text
    And I see {'Guest Birch'} text
    And I see {'1/4'} text

  Scenario: The fourth player fills the tee time
    Given the tee sheet is {'three'}
    When I tap the {'signup-cedar-0750'} button
    Then I see {'4/4'} text
    And I see {'Signed up'} text

  Scenario: A tee time that just filled up says so
    Given the tee sheet is {'race'}
    When I tap the {'signup-cedar-0750'} button
    Then I see {'That tee time just filled up.'} text
    And I see {'4/4'} text
    And I don't see {'Signed up'} text

  Scenario: Reload keeps the signup
    Given the tee sheet is {'signed'}
    When I reload the tee sheet
    Then I see {'Signed up'} text
    And I see {'Guest Birch'} text
    And I see {'1/4'} text

  Scenario: A missed server does not invent tee times
    Given the tee sheet is {'offline'}
    Then I see the tee sheet load error
    And I don't see {'7:50 AM'} text
    And I don't see {'Sign up'} text
