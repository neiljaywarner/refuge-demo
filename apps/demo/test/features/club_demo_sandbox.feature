Feature: Try-it-out club notice
  The sign-in screen shows a plain-English info card only when the server turns on
  self-serve demo mode. These scenarios run in CI through bdd_widget_test.

  Scenario: The info card stays hidden when self-serve mode is off
    Given the club sign-in screen is shown with self-serve mode off
    Then the try-it-out info card is hidden

  Scenario: The info card explains the practice space in plain English
    Given the club sign-in screen is shown with self-serve mode on
    Then the try-it-out info card is shown
    And I see text containing {'safe practice space'}
    And I see text containing {'not a permanent club yet'}

  Scenario: The info card explains who becomes Organizer and how others join
    Given the club sign-in screen is shown with self-serve mode on
    Then I see text containing {'first person who signs in with a verified email becomes the Organizer'}
    And I see text containing {'invite code'}
    And I see {'Try Interactive Demo (No Login Needed)'}

  Scenario: The info card explains what the daily reset clears
    Given the club sign-in screen is shown with self-serve mode on
    Then I see text containing {'Every night at 3:00 AM Central'}
    And I see text containing {'cleared back to empty'}
    And I see text containing {'Nothing typed here is permanent'}
