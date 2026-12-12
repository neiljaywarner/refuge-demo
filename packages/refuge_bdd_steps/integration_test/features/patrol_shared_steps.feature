Feature: Patrol BDD smoke for shared semantics steps
  Scenario: Tenant feed tab via Patrol
    Given the app is running as tenant {'belong'}
    And I am signed in as the demo member
    When I open the {'home'} tab
    Then I see {'feed_tab'}