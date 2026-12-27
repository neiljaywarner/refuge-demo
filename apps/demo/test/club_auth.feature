Feature: Invite-only club sign-in

  Scenario: A visitor without an invite sees no community content
    Given a signed-in verified visitor who was never invited
    Then only the invite code form is shown

  Scenario: A valid invite opens the member home
    Given a signed-in verified visitor with a valid invite code
    When they agree to the club rules and join
    Then the member home greets them by nickname

  Scenario: A revoked or wrong invite is refused
    When they join with a code that does not work
    Then they are told to ask the organizer for a new one

  Scenario: Only organizers manage invites
    Given a signed-in member
    Then no invite controls are shown

  Scenario: Demo Mode needs no login
    When a visitor taps Try Interactive Demo
    Then the demo opens without signing in

  Scenario: Sandbox notice stays hidden unless self-serve mode is on
    Given the invite-only sign-in screen
    When the server reports self-serve sandbox mode is off
    Then the sandbox notice is hidden

  Scenario: Sandbox notice explains first Organizer bootstrap
    Given the invite-only sign-in screen
    When the server reports self-serve sandbox mode is on
    Then I see that the first verified sign-in becomes Organizer
