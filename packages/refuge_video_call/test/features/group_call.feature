Feature: Tenant-neutral group call
  Scenario: Disabled gate builds no client
    Given group calls are disabled
    When the feature gate opens
    Then no call client is constructed

  Scenario: Lobby defaults and join spinner
    Given the lobby opens with calm defaults
    When the visitor taps join
    Then the join control shows a spinner until the call connects

  Scenario: Join leave mute camera captions refresh and recovery
    Given a call client with no live credentials
    When the visitor joins, toggles controls, refreshes the token, and recovers from an error
    Then the session returns to a connected call
