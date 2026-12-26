# Wave 1 narrator playback: play, pause, seek, passage switch, offline, load failure.
# Regenerate: dart run build_runner build --delete-conflicting-outputs
# Run: flutter test test/features/narrator_playback_test.dart

Feature: Narrator audio playback
  A listener can start, pause, and seek human narrator audio.
  Switching passages stops the previous clip. Bundled passages stay available
  offline. A narrator load failure asks before any synthetic voice.

  Scenario: Play then pause the featured narrator
    Given the app is open signed out
    When I tap the passage chip {'Matt 11:28–30'}
    And I tap the play control
    Then playback has started
    And the pause control is shown
    When I tap the play control
    Then the narrator is paused
    And read aloud did not start

  Scenario: Seeking moves the narrator position
    Given the app is open signed out
    When I tap the passage chip {'Matt 11:28–30'}
    And I tap the play control
    Then playback has started
    When I seek the narrator to {4} seconds
    Then the narrator seek is {4} seconds
    And read aloud did not start

  Scenario: Switching passages stops the previous narrator
    Given the app is open signed out
    When I tap the passage chip {'Matt 11:28–30'}
    And I tap the play control
    Then playback has started
    When I tap the passage chip {'1 Cor 13:4–7'}
    Then the heading stays {'1 Cor 13:4–7'}
    And the narrator player stopped
    And the player is quiet
    And read aloud did not start

  Scenario: Bundled narrator stays available offline
    Given the app is open signed out
    When I tap the passage chip {'Matt 11:28–30'}
    Then the bundled narrator is ready
    And the player is quiet
    And read aloud did not start

  Scenario: A narrator load failure asks before reading aloud
    Given the app is open signed out
    And the narrator load will fail
    When I start playback without waiting
    Then I am asked before the passage is read aloud
    And text to speech has not started
    When I decline read aloud
    Then the passage is not read aloud
