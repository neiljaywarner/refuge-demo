Feature: Tenant-neutral course video
  Scenario: Disabled tenant builds no runtime
    Given course video is disabled for a tenant
    When the feature gate opens
    Then no playback runtime is constructed

  Scenario: Playback URLs come from a sanitized public id
    Given a tenant with course video enabled
    When a lesson supplies a valid playback id
    Then playback and thumbnail URLs resolve over HTTPS

  Scenario: Invalid ids fall back offline
    Given a lesson with a missing or invalid playback id
    When playback is resolved
    Then the unkeyed offline stub is used

  Scenario: Player stays calm by default
    Given a configured lesson video
    When the player card loads
    Then the poster is shown and playback does not autoplay

  Scenario: Play starts a playback surface
    Given an enabled tenant and a configured lesson video
    When I tap Play
    Then a playback surface starts with the resolved HTTPS URI

  Scenario: Unconfigured sources keep the offline stub
    Given an enabled tenant and an unconfigured lesson
    When the player card loads
    Then the offline stub is shown and no playback surface starts
