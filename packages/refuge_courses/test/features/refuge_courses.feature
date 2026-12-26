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

  Scenario: Outline follows a repository that is not Listenable
    Given the player shell uses a CourseRepository that is not Listenable
    When I mark the current lesson complete
    Then the outline progress includes that lesson

  Scenario: Catalog follows a repository that is not Listenable
    Given the catalog uses a CourseRepository that is not Listenable
    When a lesson is marked complete
    Then the catalog progress includes that lesson

  Scenario: Progress failure stays retryable
    Given the player shell cannot read progress
    When I retry
    Then the outline shows the current completion count

  Scenario: Empty course keeps the catalog action
    Given a course with no lessons
    When the player shell loads
    Then I can go back to the catalog

  Scenario: Edited reflection clears the saved confirmation
    Given a saved reflection
    When I change the note
    Then the saved confirmation is gone

  Scenario: Repository failure stays retryable
    Given a lesson reader whose repository write fails
    When I save a reflection or mark the lesson complete
    Then the draft stays, the lesson stays incomplete, and I can retry

  Scenario: Stale lesson results stay on the previous lesson
    Given lesson A is still loading or saving
    When the reader switches to lesson B
    Then B does not show A's reflection, completion, or saved confirmation

  Scenario: Catalog keeps the latest reload
    Given catalog repository A is still loading
    When the catalog switches to repository B
    Then I see B's courses even if A finishes later

  Scenario: Invalid playback ids keep the offline stub
    Given a lesson with an empty or malformed playback id
    When the lesson reader loads
    Then the reader builds and the course video stays on the offline stub

  Scenario: Lesson switch clears previous lesson state
    Given lesson A has a saved reflection
    When the reader switches to lesson B before B finishes loading
    Then A's text is gone and save stays disabled until B loads

  Scenario: Unsaved reflection survives a completion progress update
    Given a lesson with an unsaved private note
    When I mark the lesson complete and progress reloads
    Then the unsaved note is still in the reflection field

  Scenario: Pending reflection save blocks lesson advance
    Given a reflection save is still in flight
    When I mark the lesson complete
    Then the reader stays on the same lesson and keeps the draft

  Scenario: Unsaved reflection survives the wide layout breakpoint
    Given a lesson with an unsaved private note on a wide player
    When the viewport resizes from 900 to 700 and back to 900
    Then the unsaved note and quiz answer are still there

  Scenario: Catalog load failure stays retryable
    Given the catalog cannot load courses
    When I retry
    Then the catalog shows the courses
