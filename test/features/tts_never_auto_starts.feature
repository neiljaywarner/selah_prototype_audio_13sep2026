# Wave 1 invariant: TTS never starts without an explicit Read aloud confirmation.
# Regenerate: dart run build_runner build --delete-conflicting-outputs
# Run: flutter test test/features/tts_never_auto_starts_test.dart

Feature: Text to speech never starts on its own
  Opening Selah, changing passages, opening settings, switching translation,
  or hitting a narrator error must not speak. Speech starts only after the
  listener confirms Read aloud.

  Scenario: Opening the app stays quiet
    Given the app is open signed out
    Then the player is quiet
    And I am not asked to read aloud
    And text to speech speak count is {0}

  Scenario: A passage chip does not start speech
    Given the app is open signed out
    When I tap the passage chip {'Matt 11:28–30'}
    Then the player is quiet
    And I am not asked to read aloud
    And text to speech speak count is {0}

  Scenario: A share link does not start speech
    Given I open the share link {'https://selahword.web.app/?ref=1+Cor+13:4-7'} while signed out
    Then I see the passage {'1 Cor 13:4-7'}
    And the player is quiet
    And I am not asked to read aloud
    And text to speech speak count is {0}

  Scenario: Opening settings does not start speech
    Given the app is open signed out
    When I open settings
    Then settings are open
    And text to speech speak count is {0}
    When I close settings
    Then the player is quiet
    And I am not asked to read aloud

  Scenario: Changing translation does not speak
    Given I open the share link {'https://selahword.web.app/?ref=John+16:32-33'} in {'BSB'} while signed out
    When I choose the {'WEB'} translation
    Then I am asked before the passage is read aloud
    And text to speech has not started
    And text to speech speak count is {0}

  Scenario: Confirming read aloud is required before speech
    Given I open the share link {'https://selahword.web.app/?ref=John+16:32-33'} in {'BSB'} while signed out
    When I play the shared passage
    Then I am asked before the passage is read aloud
    And text to speech speak count is {0}
    When I confirm read aloud
    Then the passage is read aloud
    And text to speech speak count is {1}

  Scenario: A saved chapter chip stays quiet
    Given I have {'John 3'} in My Passages
    When I tap the passage chip {'John 3'}
    Then the heading stays {'John 3'}
    And the player is quiet
    And I am not asked to read aloud
    And text to speech speak count is {0}
