Feature: Organizer / Member view switch and moderation preview (Part of #212)

  Scenario: First paint is the Member view with an Invite-only badge
    Given the demo URL includes "?preset=kpop-club"
    When the demo shell loads
    Then I see "View as: Member | Organizer · Demo preview"
    And I see the "Invite-only" badge
    And I do not see "Pause space"
    And I do not see "Hide post"

  Scenario: Switching to Organizer view reveals demo-preview moderation controls
    Given the Member view is showing
    When I switch View as to Organizer
    Then I see "Pause space"
    And I see "Hide post"
    And the controls are labeled as a demo preview

  Scenario: Hiding a post removes it from Organizer and Member feeds until restored
    Given Organizer view is showing
    When I hide a feed post
    Then that post is gone from the Organizer feed
    And switching back to Member view still hides that post
    When I switch to Organizer and tap Restore
    Then the hidden post is visible again

  Scenario: Pausing a space blocks Member posts until the organizer resumes
    Given Organizer view is showing
    When I tap "Pause space"
    Then I see "Space paused by organizer · Demo preview"
    And Member view cannot submit a new post
    When I resume the space
    Then Member view can submit a new post again
