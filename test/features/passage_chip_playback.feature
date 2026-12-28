# Curated passage chips start human narrator playback immediately.
# TTS must never start from a chip tap.
# Regenerate: dart run build_runner build --delete-conflicting-outputs
# Run: flutter test test/features/passage_chip_playback_test.dart

Feature: A curated passage chip starts narrator playback
  Tapping a curated passage chip loads that passage and starts the human narrator.
  Text to speech never starts from a chip tap.

  Scenario: Tapping Matt starts narrator playback
    Given the app is open signed out
    When I tap the passage chip {'Matt 11:28–30'}
    Then the heading stays {'Matt 11:28–30'}
    And the passage chip {'Matt 11:28–30'} is selected
    And the passage chip {'1 Cor 13:4–7'} is not selected
    And playback has started
    And read aloud did not start
