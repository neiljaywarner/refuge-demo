Feature: Shared club schedule
  Scenario: Golf capacity is protected when customers race
    Given three golfers are booked in the same four-player slot
    When two guests race to take the final place
    Then one succeeds and the other sees a full slot

  Scenario: Changing pace groups leaves different runs alone
    Given a guest has RSVPs for Saturday and Tuesday
    When the guest changes pace groups on Saturday
    Then only the Saturday RSVP moves

  Scenario: Shared counts do not disclose another guest's write ID
    Given one guest is signed up
    When a different guest or anonymous visitor fetches the sheet
    Then the count and display name are visible, but the write ID is absent
    And the original guest still sees their booking after fetching again

  Scenario: A slot ID cannot be used with the wrong club
    Given a golf booking
    When a guest tries to cancel it through a Lakeside run
    Then the write is rejected and the golf booking is unchanged
