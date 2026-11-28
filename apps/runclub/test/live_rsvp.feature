Feature: Lakeside run club RSVPs

  Scenario: A guest RSVPs to a pace group
    Given the schedule is {'empty'}
    When I tap the {'rsvp-lakeside-sat-easy'} rsvp
    Then I see {'Going'} text
    And I see {'Guest Willow'} text
    And I see {'1 going'} text
    And I see {'Live'} text

  Scenario: Moving pace groups keeps a single RSVP and updates the count
    Given the schedule is {'easy'}
    When I tap the {'rsvp-lakeside-sat-steady'} rsvp
    Then the Saturday RSVP moved to Steady
    And I see {'Guest Willow'} text
    And I see {'1 going'} text

  Scenario: Reload keeps the RSVP
    Given the schedule is {'steady'}
    When I reload the schedule
    Then I see {'Going'} text
    And I see {'Guest Willow'} text
    And I see {'1 going'} text

  Scenario: A missed server shows no made-up counts
    Given the schedule is {'offline'}
    Then I see the server miss
