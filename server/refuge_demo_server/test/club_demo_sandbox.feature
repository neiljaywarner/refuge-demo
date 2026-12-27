Feature: Self-serve demo sandbox bootstrap

  Scenario: Default mode keeps the configured bootstrap email
    Given self-serve sandbox mode is off
    And the club has 0 members
    When a verified visitor who is not the configured organizer signs in
    Then they are not a member
    And only the configured organizer email can claim the first organizer seat

  Scenario: Self-serve mode lets the first verified email become Organizer
    Given self-serve sandbox mode is on
    And the club has 0 members
    When the first verified visitor signs in with their own email
    Then they become Organizer

  Scenario: Later verified visitors still need an invite
    Given self-serve sandbox mode is on
    And the club already has an organizer
    When a second verified visitor signs in
    Then they are not promoted
    And they must join with an invite code
