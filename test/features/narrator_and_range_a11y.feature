# Issue #275 — Clean accessibility labels for narrator badge and verse-range chips.

Feature: Accessible narrator and passage range labels
  Screen readers should announce plain English labels without decorative emojis
  or raw en dashes.

  Scenario: Narrator badge announces clean English without emoji
    Given the Selah player screen is rendered with narrator audio active
    Then the narrator badge semantics label is "Human Narrator"
    And no semantics label on the narrator badge contains a decorative emoji

  Scenario: Verse-range preset chips speak natural "to" phrasing
    Given a preset chip displays "1 Cor 13:4–7"
    Then its semantics label is "1 Cor 13:4 to 7"
    And a popular chip displaying "🌱 Popular" has semantics label "Popular"
