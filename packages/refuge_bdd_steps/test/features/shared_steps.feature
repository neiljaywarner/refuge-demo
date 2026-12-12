Feature: Shared steps work for any tenant
  Scenario Outline: Same feature, different tenant
    Given the app is running as tenant <tenant>
    And I am signed in as the demo member
    When I open the {'home'} tab
    Then I see {'feed_tab'}

    Examples:
      | tenant   |
      | 'belong' |
      | 'bema'   |

  Scenario: Semantics label and spinner while busy
    Given the app is running as tenant {'belong'}
    And sensory mode is {'sage'}
    When I tap {'sensory_theme_toggle_button'}
    Then {'feed_tab'} shows a spinner
    And {'reflection_composer'} is disabled while busy
    And I see semantics label {'Feed'} on {'feed_tab'}