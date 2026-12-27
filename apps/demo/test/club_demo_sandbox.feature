Feature: Demo sandbox notice

  Scenario: The sandbox notice stays hidden when self-serve mode is off
    Given the invite-only sign-in screen is shown
    And the server reports self-serve sandbox mode is off
    Then the sandbox notice is hidden

  Scenario: The sandbox notice explains first-organizer bootstrap and daily reset
    Given the invite-only sign-in screen is shown
    And the server reports self-serve sandbox mode is on
    Then I see that the first verified sign-in becomes Organizer
    And I see the configured reset notice
