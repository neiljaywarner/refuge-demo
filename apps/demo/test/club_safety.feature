Feature: Preteen safety in the invite-only club

  Scenario: Direct messages are off until the organizer and both members allow them
    When a member sends a direct message by default
    Then the server refuses it

  Scenario: A paused space or a muted member cannot post
    When the space is paused or the member is muted
    Then the server refuses new posts and comments

  Scenario: Reports reach moderators and every action is logged
    When a member reports a post and a moderator hides it
    Then the post leaves the feed and the organizer sees both actions

  Scenario: Spoilers stay covered until tapped
    Given a post a moderator blurred
    Then its text shows only after a tap
