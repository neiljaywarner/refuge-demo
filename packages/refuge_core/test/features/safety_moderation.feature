Feature: Shared preteen safety and moderation toolkit
  Tenant-neutral tools for reports, hide, mute, pause, mutual-opt-in DMs, and an audit log.

  Scenario: Member report lands in the moderator queue
    Given a club space with preteen-safe defaults
    When a member reports a post
    Then the report is waiting in the moderator queue
    And the audit log records the report

  Scenario: Moderator hides reported content
    Given a reported post in the moderator queue
    When a moderator hides that post
    Then the post is hidden
    And the audit log records the hide

  Scenario: Moderator mutes a member
    Given a club space with preteen-safe defaults
    When a moderator mutes a member
    Then that member cannot post
    And the audit log records the mute

  Scenario: Organizer pauses a space
    Given a club space with preteen-safe defaults
    When an organizer pauses the space
    Then members cannot post
    And the audit log records the pause

  Scenario: Direct messages need mutual opt-in
    Given a club space with preteen-safe defaults
    When only one member allows direct messages
    Then a direct message between them is blocked
    When both members allow direct messages
    Then a direct message between them is allowed

  Scenario: Open defaults still allow a direct message without opt-in
    Given a club space with open defaults
    When two members have not opted in
    Then a direct message between them is allowed

  Scenario: Audit timestamps stay in UTC
    Given a club space with preteen-safe defaults
    When a member reports a post with a local timestamp
    Then the report and audit log store that instant in UTC

  Scenario: Post and message IDs stay separate
    Given a post and a message that share the same identifier
    When a moderator hides the post
    Then the message stays visible
    And the message report stays in the moderator queue

  Scenario: A second report of the same target is ignored
    Given a reported post in the moderator queue
    When a member reports that same post again
    Then the moderator queue still has one report
    And the audit log still has one report entry
