Feature: Neutral maker feed sync
  Scenario: An offline workshop message shows up on a second client
    Given the demo flavor is neutral
    And PowerSync replicates maker_messages from the demo database
    When a client writes a workshop message while offline
    And that client uploads the message with a demo token
    Then a second client reads the same message "Northstar Maker Collective workshop note" in channel "workshop"
