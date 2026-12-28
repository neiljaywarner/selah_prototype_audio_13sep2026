# Issue #307 — Give more vertical space and prominence to the Bible text.

Feature: Scripture-first layout
  Selah keeps the Bible text as the center of the screen. Passage search and
  curated chips stay one tap away, and playback stays in a docked bottom bar.

  Scenario: Passage picker opens from the reference pill
    Given the Selah player screen is rendered with no stored Focus Mode
    Then the passage picker is closed
    When I open the passage picker
    Then curated passage chips are available
    And passage search is available
