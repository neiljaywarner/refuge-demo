Feature: Lakeside run club RSVPs
  Scenario: Schedule shows the Saturday long run
    Given the demo server has Lakeside pace groups
    When the schedule loads
    Then I see "Lakeside Run Club"
    And I see "Saturday 7:00 AM: Long Run"
    And I see "Easy · 11:00+ /mi"
    And I see "Live"
    And I see "real shared data"

  Scenario: A guest can RSVP to a pace group
    Given Saturday Easy has no RSVPs
    When I tap I'm in for Saturday Easy
    Then I see "Going"
    And I see "Guest Willow"
    And I see "1 going"

  Scenario: Switching pace groups keeps a single RSVP
    Given I am going on Saturday Easy
    When I tap I'm in for Saturday Steady
    Then Saturday Easy is open
    And Saturday Steady shows Going

  Scenario: Cancel removes the RSVP
    Given I am going on Saturday Easy
    When I cancel that RSVP
    Then Saturday Easy is open
    And I do not see "Guest Willow"

  Scenario: A full pace group still lists only the first three names
    Given Saturday Fast has four RSVPs
    When the schedule loads
    Then I see "4 going"
    And I see "Guest 1, Guest 2, Guest 3 +1"

  Scenario: A missed server shows no made-up counts
    Given the club server cannot be reached
    When the schedule loads
    Then I see "Can't reach the server."
    And I do not see "going"
    And I do not see "Live"
