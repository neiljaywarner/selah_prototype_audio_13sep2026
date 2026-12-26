# Issue #282 — YouVersion Platform verse images for Memorize & Share backgrounds.

Feature: YouVersion verse-art backgrounds with calm fallback
  When memorizing or sharing a passage, Selah can display matching verse art
  from YouVersion Platform behind the scripture text or reference card.
  Until an app key or proxy URL is configured, Selah shows its calm indigo
  and amber gradient without making network requests.

  Scenario: Passage reference converts safely to YouVersion USFM passage_id
    Given the passage is "1 Cor 13:4–7"
    Then the YouVersion passage_id is "1CO.13.4-7"
    And a chapter-only passage "Psalm 23" resolves to "PSA.23.1" so /v1/images never returns HTTP 400

  Scenario: Unconfigured client makes zero network calls
    Given neither YVP_APP_KEY nor YVP_PROXY_BASE_URL is configured
    When verse art is requested for "John 3:16"
    Then zero HTTP requests are made
    And the calm gradient fallback is rendered cleanly

  Scenario: Configured response renders background image with mandatory attribution
    Given YouVersion returns an image with attribution "© YouVersion"
    When VerseArtBackground renders for a Memorize or Share surface
    Then the image uses the requested rendition size ("card" or "full")
    And the visible attribution credit "© YouVersion" is displayed
    And a darkened scrim protects text legibility over the artwork
