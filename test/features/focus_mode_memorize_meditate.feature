# Issues #190 / #287 — Memorize-first and Meditate-first Focus Mode MVP.

Feature: Focus Mode for Mary Memorizer and Mike Meditator
  Selah keeps a calm Meditate-first default for Mike, and lets Mary switch
  to Memorize-first for verse recall. The choice is saved locally. Narrator
  audio stays preferred, and TTS never starts on its own.

  Scenario: Default launch stays Meditate-first
    Given the Selah player screen is rendered with no stored Focus Mode
    Then Meditate-first is selected
    And memorize drills are hidden
    And the passage loops with the calm 3x default

  Scenario: Mary can switch to Memorize-first from the player
    Given the Selah player screen is rendered with no stored Focus Mode
    When I choose Memorize-first
    Then memorize practice controls are shown
    And first-letter and hidden recall are available
    And the passage uses continuous loop practice
    And TTS has not started

  Scenario: Mike can return to Meditate-first
    Given Memorize-first is active
    When I choose Meditate-first
    Then memorize drills are hidden
    And the full scripture text is readable again
    And TTS has not started

  Scenario: Focus Mode is stored and restored
    Given I chose Memorize-first in Settings
    When Selah is opened again
    Then Memorize-first is still selected
    And TTS has not started
