Feature: Tenant-neutral course MVP
  Scenario: Catalog lists generic courses
    Given the in-memory catalog has sample courses
    When the catalog loads
    Then I see "Community Building 101"

  Scenario: Learner opens a lesson from the outline
    Given a course is open in the player shell
    When I select the next lesson
    Then the lesson reader shows that lesson

  Scenario: Video lesson stays poster-first
    Given a lesson with a public playback id
    When the lesson reader loads
    Then the course video card is shown and playback does not autoplay

  Scenario: Quiz gives immediate feedback
    Given a lesson with a knowledge check
    When I choose an answer
    Then I see whether the answer is correct

  Scenario: Reflection stays on the repository
    Given a lesson with a reflection prompt
    When I save a private note
    Then the repository returns that note

  Scenario: Mark complete updates progress
    Given a lesson that is not complete
    When I mark it complete
    Then the outline progress includes that lesson
