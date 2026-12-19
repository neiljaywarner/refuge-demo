Feature: Neutral demo journeys
  Scenario: Home shows the maker collective and seeded spaces
    Given the demo flavor is neutral
    Then I see {'Northstar Maker Collective'}
    And I see {'Show & Tell'}
    And I see {'Workshop Notes'}
    And I see id {'composer_post_button'}

  Scenario: Visitor walks Feed and Profile
    Given the demo flavor is neutral
    When I tap id {'demo_nav_feed'}
    Then I see {'Checklist for organizing shared shop benches'}
    When I tap id {'demo_nav_profile'}
    Then I see {'Maya Chen'}
    And I see {'@maya_builds'}

  Scenario: Visitor posts a Show and Tell note
    Given the demo flavor is neutral
    When I enter {'Weekend CNC enclosure test fit'} into id {'composer_post_input'}
    And I tap id {'composer_post_button'}
    Then I see {'Weekend CNC enclosure test fit'}
    And I see {'Quiet workspace setup for weekend electronics projects'}

  Scenario: Visitor sends a direct message to a seeded person
    Given the demo flavor is neutral
    When I tap {'To Alex Rivera'}
    And I enter {'Can I borrow the laser jig on Saturday?'} into id {'dm_message_input'}
    And I tap id {'dm_message_button'}
    Then I see {'Can I borrow the laser jig on Saturday?'}
    And I see {'To Alex Rivera'}
