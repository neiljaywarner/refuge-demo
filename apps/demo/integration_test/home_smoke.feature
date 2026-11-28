Feature: Patrol home smoke
  Scenario: The app launches on the maker collective
    Given the demo flavor is neutral
    When the Patrol home smoke runs
    Then I see "Northstar Maker Collective"
