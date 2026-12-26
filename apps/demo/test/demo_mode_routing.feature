Feature: Demo Mode Routing

  Scenario: Navigating to specific demo paths shows the demo banner
    Given I navigate to "https://kpop.example.com/demo/kpop-club"
    Then I should see the demo banner with text "Demo Mode | Previewing Organizer & Member Views"
    And I should not see the invite gate
    And I should not see the invite only badge

  Scenario: Alternative paths also trigger demo mode
    Given I navigate to "https://kpop.example.com/demomode"
    Then I should see the demo banner
    When I navigate to "https://kpop.example.com/?preset=kpop-club"
    Then I should see the demo banner

  Scenario: Root URL shows the invite gate
    Given I navigate to "https://kpop.example.com/"
    Then I should see the invite gate with text "Try Interactive Demo (No Login Needed)"
    And I should not see the demo banner

  Scenario: Toggling between demo mode and sign in
    Given I navigate to "https://kpop.example.com/"
    When I tap the "Try Demo" button
    Then I should see the demo banner
    When I tap the "Real Sign In" button
    Then I should see the invite gate again

  Scenario: Demo mode content verification
    Given I navigate to "https://kpop.example.com/demo/kpop-club"
    Then I should see text containing "going"
    And I should not see text containing "spots open"

  Scenario: Organizer blurs a seeded report in Demo Mode
    Given the app is opened at /demo/kpop-club
    When the organizer taps Blur Spoiler on the seeded report
    Then the report leaves the queue and the audit log is visible
