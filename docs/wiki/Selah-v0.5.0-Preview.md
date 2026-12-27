# Selah v0.5.0 Preview: Focus Mode, Sharing, and Known Issues

> **Preview:** [https://selahword-pre.web.app](https://selahword-pre.web.app) (v0.5.0+54)
> **Live site:** [https://selahword.web.app](https://selahword.web.app) (v0.4.1+53, unchanged until the preview is approved for release)
> **Related:** [Focus Mode guide](Focus-Mode-Memorize-and-Meditate) · [Mary Memorizer & Mike Meditator UX Guide](Personas-Mary-Memorizer-and-Mike-Meditator) · [Firebase Hosting Previews](Firebase-Hosting-Preview-Channels)

The preview site is a separate Firebase Hosting site. Trying it does not change the live site.

---

## What's new in v0.5.0

- **Focus Mode.** A **Meditate-first** / **Memorize-first** switch sits on the player and in Settings.
  - **Meditate-first** (default) keeps calm listening and reading, with a 3x loop and a 4s silent reflection gap.
  - **Memorize-first** opens **Memorize this passage** with **Full text**, **First letters**, and **Hide words**, and uses a continuous loop with no gap.
  - Selah remembers the choice after a reload. Text-to-speech never starts on its own.
- **Passage sharing.** A shared link opens the same passage with no account, and the share message includes the verse text. A broken link shows a friendly message.
- **My Passages** keeps the exact verse range that was saved.
- **Popular** lists passages the community has meditated on (All-Time, Month, Week).
- **Clearer screen-reader labels** for the narrator badge and passage range chips.
- **ESV human narration** by David Cochran Heath, carried over from the v0.4.1 ESV soft launch.

The preview also includes two follow-up fixes that are still open pull requests: curated-label, narrator-switch, and offline-banner fixes (#300), and keyboard access plus safer Focus Mode saving (#301).

---

## A short review checklist

1. Open the preview and look at the first screen before tapping anything.
2. Tap **1 Cor 13:4-7** or **1 Peter 5:7-9** and press **Play**. Listen to the narrator and the quiet pause between repeats.
3. Switch between **Meditate-first** and **Memorize-first**.
4. In Memorize-first, try **Full text**, **First letters**, and **Hide words**, then switch back.
5. Reload the page and check that the chosen mode is remembered.
6. Share a passage and open the shared link.

---

## Known issues

- **Starter text wording.** On first load, before a passage is selected or played, the starter text for 1 Corinthians 13:4-7 shows NIV-style wording under the ESV label. The ESV text appears once the passage is selected or played. This was already present in v0.4.1.
- **Phone layout.** On a 390x844 phone screen, the large Play button sits just below the bottom edge until you scroll. The smaller **Play** button beside the search field stays visible.
- **First letters and the translation tag.** In **First letters** mode, the trailing "(ESV)" tag is masked to "(E__)".
- **Other translations.** NIV and other translations on the web remain a separate licensing decision. The current release is ESV-first.
