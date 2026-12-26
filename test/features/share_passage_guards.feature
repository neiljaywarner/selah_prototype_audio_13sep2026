# Share-link guards for empty, reversed, and unknown references.
# Regenerate: dart run build_runner build --delete-conflicting-outputs
# Run: flutter test test/features/share_passage_guards_test.dart

Feature: Share passage guards
  A broken or empty share reference stays on the player with a friendly error.
  Sharing is unavailable until a real passage is loaded. Read-aloud stays off.

  Scenario: An unknown share reference shows a friendly error
    Given I open the share link {'https://selahword.web.app/?ref=NotABook+99:1'} while signed out
    Then I see a friendly passage error
    And the player is not blank
    And playback is unavailable
    And sharing the current passage is unavailable
    And I am not asked to read aloud
    And text to speech speak count is {0}

  Scenario: A reversed verse range shows a friendly error
    Given I open the share link {'https://selahword.web.app/?ref=1+Cor+13:7-4'} while signed out
    Then I see a friendly error for {'1 Cor 13:7-4'}
    And playback is unavailable
    And sharing the current passage is unavailable
    And I am not asked to read aloud

  Scenario: An out-of-range chapter shows a friendly error
    Given I open the share link {'https://selahword.web.app/?ref=John+99'} while signed out
    Then I see a friendly error for {'John 99'}
    And playback is unavailable
    And the player is not blank

  Scenario: Sharing stays available for a loaded passage
    Given the passage playing is {'1 Cor 13:4-7'}
    When I share the current passage
    Then the share link contains {'https://selahword.web.app/?ref=1+Cor+13:4-7'}
    And the share payload contains {'1 Cor 13:4-7'}
    And read aloud did not start
