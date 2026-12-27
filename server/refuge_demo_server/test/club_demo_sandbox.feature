Feature: Self-serve demo club and nightly reset
  Server-side behavior of the opt-in self-serve demo club (sometimes called a "sandbox").
  This file is a readable specification. The server test suite does not execute .feature
  files directly; each scenario names the Dart test that checks it.

  Scenario: Default mode keeps the configured bootstrap email
    Given self-serve demo mode is off
    And the club has 0 members
    When a verified visitor who is not the configured organizer signs in
    Then they are not a member
    And only the configured organizer email can claim the first organizer seat
    # Verified by club_auth_service_test.dart:
    #   "nobody becomes organizer without the bootstrap email"
    #   "sandbox metadata stays hidden unless self-serve is enabled"
    #   "self-serve flag is off unless the env value is exactly true"

  Scenario: Self-serve mode lets the first verified email become Organizer
    Given self-serve demo mode is on
    And the club has 0 members
    When the first verified visitor signs in with their own email
    Then they become Organizer
    # Verified by club_auth_service_test.dart:
    #   "self-serve first verified email becomes organizer; the next user needs an invite"

  Scenario: Later verified visitors still need an invite
    Given self-serve demo mode is on
    And the club already has an organizer
    When a second verified visitor signs in
    Then they are not promoted
    And they must join with an invite code
    # Verified by club_auth_service_test.dart:
    #   "self-serve first verified email becomes organizer; the next user needs an invite"

  Scenario: Two simultaneous first sign-ins seat only one Organizer
    Given self-serve demo mode is on
    And the club has 0 members
    When two verified visitors sign in at the same moment
    Then exactly one of them becomes Organizer
    And the other is not a member and must join with an invite code
    # Verified by club_auth_service_test.dart:
    #   "self-serve concurrent first sign-ins promote only one organizer"
    # Verified by club_auth_store_test.dart:
    #   "concurrent claimFirstOrganizer promotes exactly one organizer"

  Scenario: An invalid invite code is refused
    Given self-serve demo mode is on
    And the club already has an organizer
    When a later verified visitor joins with a code that does not work
    Then the join is refused with "invalid_invite"
    And they are not a member
    # Verified by club_auth_service_test.dart:
    #   "self-serve first verified email becomes organizer; the next user needs an invite"
    #   "invalid or expired/revoked codes return 403"

  Scenario: A valid invite code joins the visitor as a Member
    Given the club already has an organizer
    And the organizer created an invite code
    When a verified visitor agrees to the club rules and joins with that code
    Then they become a Member
    And the member home opens for them
    # Verified by club_auth_service_test.dart:
    #   "valid code joins with role member and allows access"

  Scenario: The nightly reset clears the eight club tables
    Given the demo club has members, invite codes, posts, reports, mutes, and settings
    When the nightly reset script runs with its confirmation and an explicit database name
    Then these eight tables are emptied: club_reports, club_content, club_mutes,
      club_dm_optin, club_settings, club_invites, club_members, and club_audit
    And the club is empty again, so the next first verified sign-in becomes Organizer
    # The script is infra/scripts/reset_club_demo.sh. Its refusal guards (missing
    # confirmation, missing database name, and zero or several matching containers)
    # are checked by infra/scripts/verify_club_demo_reset.sh in CI.

  Scenario: The nightly reset refuses to run without its safeguards
    Given the confirmation value or the target database name is missing
    Or the Postgres container lookup finds zero or several containers
    When the reset script runs
    Then it stops before touching any database
    # Verified by infra/scripts/verify_club_demo_reset.sh

  Scenario: The audit log stays append-only after the nightly reset
    Given the reset temporarily disables the club_audit_no_change trigger inside one transaction
    When the reset commits, or fails and rolls back
    Then the club_audit_no_change trigger is enabled again
    And the database refuses to edit, delete, or truncate audit rows
    # The trigger change is transactional in reset_club_demo.sh.
    # Verified by club_safety_store_test.dart (Postgres):
    #   "the database refuses to edit or erase the audit log"

  Scenario: A reported post can be hidden by a moderator
    Given a member posted in the club
    When another member reports the post as a safety concern
    Then the post appears in the organizer and moderator "Reported posts" queue
    When a moderator hides the post
    Then the post leaves the member feed
    And the report leaves the queue
    # Verified by club_safety_service_test.dart:
    #   "Reports and moderation: hide, blur, queue"

  Scenario: The audit log records the report and the hide, and stays saved in the database
    Given a member reported a post and a moderator hid it
    When the organizer opens the audit log
    Then the log lists the "report" and "hide" actions with who did them and when
    And only organizers can read the audit log
    # Verified by club_safety_service_test.dart:
    #   "Audit logs"
    #   "Permissions: member vs moderator restrictions"
    # Verified by club_safety_store_test.dart:
    #   "audit keeps order"
    #   "membership changes commit with their audit record" (Postgres)
