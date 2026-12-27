# Changelog

All notable changes to the **Selah Scripture Audio Meditation** project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

---

## [0.5.0+54] - 2026-12-25 (Wave 1 Early Listeners)

This release is on `main` and is published to the preview site, [https://selahword-pre.web.app](https://selahword-pre.web.app). The live site, [https://selahword.web.app](https://selahword.web.app), still serves **v0.4.1+53** until the preview is approved for release.

### Added
- **Focus Mode (#190, #287, PR #298)**: A **Meditate-first** (default) / **Memorize-first** switch on the player, under My Passages, and in Settings.
  - **Meditate-first** keeps the calm listening and reading experience: human narrator, **3x** loop, and a **4s** silent reflection gap.
  - **Memorize-first** opens **Memorize this passage** with three recall steps: **Full text**, **First letters**, and **Hide words**. Its loop-friendly defaults are a continuous loop and a **0s** gap.
  - The choice is saved on the device and restored after a reload. Text-to-speech never starts on its own.
- **Popular Passages (PR #232)**: A **Popular** chip lists passages the community has meditated on, by All-Time, Month, and Week.
- **Passage sharing (PR #244, PR #278)**: Share a passage reference as a link that opens the same passage with no account. The share message includes the loaded verse text. A broken or unknown link shows a friendly message and does not open a passage.
- **YouVersion verse-art groundwork (#282, PR #286)**: Client groundwork plus a calm gradient fallback backdrop for the Memorize and Share cards.
- **Secret scanning guard (#270, PR #285)**: `tool/secret_scan.dart` checks `lib/`, `web/`, and `build/web/` for leaked tokens or secret `--dart-define` defaults.

### Changed
- **My Passages keeps exact verse ranges (PR #267)**: Saved passages keep the exact range that was selected.
- **Passage chips, duration bar, and launcher name (PR #279)**: Clearer curated passage chips and duration bar, and the launcher name is **Selah**.
- **Cleaner screen-reader labels (#275, PR #284)**: The narrator badge announces "Human Narrator" without emoji, and range chips are read with "to" (for example, "1 Cor 13:4 to 7").
- **Honest early-beta README and ESV.org attribution (#195, PR #285)**.
- **Android builds on main (PR #280)**: Main-branch Android APKs are uploaded to Firebase App Distribution.

### Preview follow-ups (not yet merged to `main`)
The preview site also includes two open pull requests:
- **PR #300**: The "Curated Selah Meditation" label appears only when the passage matches the curated excerpt; the Settings preview-narrator switch has an accessible name; the offline state is set only when scripture really came from the offline cache.
- **PR #301**: Focus Mode and recall controls work from the keyboard (Tab, Enter, Space); a failed Focus Mode save restores the listener's previous loop and gap settings; at least one full passage line stays visible at 2x text size on compact screens.

### Known issues
- **Starter text wording**: On first load, before a passage chip is tapped or Play is pressed, the starter text for 1 Corinthians 13:4-7 shows NIV-style wording under the ESV label. The Crossway ESV text loads once the passage is selected or played. This was already present in v0.4.1.
- **Phone layout**: On a 390x844 phone screen, the Focus Mode bar pushes the large Play button just below the bottom edge. The smaller **Play** button beside the search field stays visible.
- **First letters and the translation tag**: In **First letters** mode, the trailing "(ESV)" tag is masked to "(E__)".

---

## [0.4.1] - Live release (v0.4.1+53)

The version currently served at [https://selahword.web.app](https://selahword.web.app).

### Added
- **ESV soft launch**: Crossway ESV text and human narrator audio (David Cochran Heath) for passages, with ESV as the default translation.
- Other translations and shuffle sit behind a preview switch in Settings.
- The About dialog shows ESV information and v0.4.1 release notes, and the search field matches the passage that is loaded.

### Fixed
- No text-to-speech on ESV passages.
- Web audio playback blocked by CORS.
- Replay starts from the beginning on the second play, including after a passage finishes.

---

## [0.2.4] - 2026-10-12

### Added
- **Curated Human Narrator Bundling (#54)**: Pre-bundled zero-key offline human narrator audio for 6 curated passages (Matthew 11:28-30, 1 Cor 13:4-7, Romans 8:31-39, Psalm 23, Psalm 62:1-2, Colossians 1:1-2) in BSB and WEB.
- **3-State Offline Status Indicator (#65)**: Visible badge in AppBar clearly distinguishing `Bundled` (emerald, zero data), `Cached` (amber, local storage), and `Streaming` (indigo, active Wi-Fi/LTE).
- **3-Face Feedback Funnel (#55)**: Replaced generic review prompts with a 3-face sentiment funnel (😊/😐/😞) routing positive ratings to public stores while protecting ratings by funneling neutral/critical feedback and prayers directly to the private developer triage hub.
- **BetterFeedback Screenshot Annotation (#55)**: Interactive on-screen drawing allowing believers and testers to highlight visual alignment issues directly on screenshots before submission.
- **Remote Config Feature Gating (#67)**: Community feature voting is safely concealed by default (`featureVotingEnabled: false`) to preserve meditative focus, with an opt-in "Show Work-in-Progress Features" toggle in Settings.
- **Dynamic Knob Repetitions & A/B Telemetry (#71, #79)**: Adaptable repetition controls supporting discrete presets (1, 3, 7, ∞) and granular slider options with `select_knob_value` analytics logging.
- **Release Verification & Live Web Deploy (#59)**: Deployed to Firebase Web Hosting (`https://selahword.web.app`) and verified on physical Google Pixel 9a (Grade B+ / 88.5%).

### Fixed
- **Recursive Audio Clipping (#64)**: Resolved nested clipping loops on excerpted passages by resetting position cleanly prior to new interval loops.
- **Uncurated Passage SnackBar Fallback**: Searching uncurated passage references now always presents an interactive "Request" action, dynamically routing to Feature Voting or private developer feedback.
- **Top Bar Uncluttering (#54)**: Relocated diagnostic consoles and Talker telemetry into the overflow popup menu.

---

## [0.2.1] - 2026-10-11

### Added
- **Curated Passage Clipping & Excerpt Engine (`PassageExcerpt`)**: Plays excerpted passages (e.g. 1 Corinthians 13:4–7) by clipping the native API.Bible stream directly via `just_audio` `setClip(start: 39.6s, end: 72.5s)`. Audio starts precisely on verse 4 (*"Love is patient..."*) and stops cleanly at the end of verse 7 into the reflection pause gap and repeat cycles.
- **Smart Book & Chapter Picker with Numeric Keyboard**: Detects full or abbreviated book queries (e.g. `"John "`, `"Rom "`, `"1 Cor "`), shows a gold badge indicator, and automatically switches the on-screen keyboard to `TextInputType.number` for instant chapter selection.
- **Doorbell.io REST Feedback Integration**: Replaced third-party web views with direct REST API submission supporting NPS ratings (1–10), sentiment analysis (`positive`, `neutral`, `negative`), tags, and app telemetry metadata without hardcoded secrets.
- **WhisperX Karaoke Highlighting**: Bundled and normalized phoneme-level word and verse timestamps for 1 Corinthians 13 (`BSB` and `WEB`) with real-time gold amber (`#FBBF24`) highlighting at character index 0.
- **NIV Audio Narration**: Full OT+NT Listener's Bible narration (Max McLean) via API.Bible with FUMS token tracking.
- **Marionette MCP Automation**: Automated UI testing, live driving, and screenshot verification on real devices (Pixel 9a) and iOS Simulator.
- **Talker In-App Live Telemetry**: Integrated `talker_flutter: ^5.1.20` with dedicated in-app live diagnostics viewer (`Icons.monitor_heart_outlined`).
- **Comprehensive Test Suite**: 49 unit and widget tests passing across canon, parser, excerpts, cache, voting, and player screens.

### Fixed
- **1 Corinthians 13 Seek & End Boundary**: Fixed audio playing verses 1–3 by seeking directly to 39.6s on start and loop wraps, and clipping playback at 72.5s so it halts after verse 7.
- **Preset Chips Visual Fade**: Removed linear alpha gradient mask truncation on chapter preset numbers.
- **Inner Widget Architecture**: Migrated all `_build...` methods returning widgets to dedicated inner `StatelessWidget` / `ConsumerStatefulWidget` classes per Flutter best practices.

---

## [0.2.0] - 2026-10-04

### Added
- **CodeWithAndrea Feature-First Architecture**: Refactored monolithic `main.dart` into modular layers under `lib/src/` (`core/`, `features/meditation/domain/`, `application/`, `presentation/`).
- **Verified API.Bible Audio IDs**:
  - `aadc8a2f4bdb467b-01`: **Berean Standard Audio Bible (BSB)** — Full Bible narration across all 66 books (both Old & New Testaments).
  - `105a06b6146d11e7-01`: **World English Bible (WEB)** — Drama New Testament audio narration.
- **Smart Audio Routing Engine**:
  - Automatically routes BSB (Old & New Testament) to human spoken audio streams via API.Bible.
  - Automatically routes WEB New Testament to human spoken audio streams via API.Bible.
  - Automatically routes WEB Old Testament to peaceful Text-to-Speech (TTS) because API.Bible does not offer an Old Testament WEB audio stream.
  - Automatically routes single verse queries (e.g. `Psalm 46:10`, `John 14:27`) to TTS with word-by-word karaoke highlighting.
  - Resilient automatic fallback to TTS if audio streams fail or encounter CORS restrictions.
- **Canonical Bible Validation (`BibleCanon`)**: Full metadata for all 66 canonical books (39 OT, 27 NT) with strict chapter boundary validation (e.g. Jude: 1 ch, Psalms: 150 ch).
- **Curated Topic Tabs**: Dedicated meditation categories for **Hope**, **Faith**, **Peace**, **Comfort**, and **Strength** with quick-launch chapter chips.
- **Browse 66 Books & Chapters Dialog**: Interactive modal to filter and jump to any canonical book and validated chapter.
- **Multi-Provider Analytics Wrapper**:
  - Dispatches non-blocking, zero-latency events via `unawaited(...)` from `dart:async`.
  - **Aptabase** analytics provider (`aptabase_flutter`).
  - **Firebase Analytics** provider with Firebase Installations ID tracking.
  - **PostHog** analytics stub.
- **BaaS Abstraction Interfaces**: Created abstract `AuthRepository` and `ScriptureUserDataRepository` to isolate Firebase dependencies from UI logic and allow effortless switching.
- **Feature Roadmap & Feedback Voting Modal**:
  - In-app community voting board for upcoming features.
  - Doorbell.io direct feedback submission client with local fallback.
  - Configurable via `userorient_flutter` when `USERORIENT_KEY` is provided.
- **Firebase Hosting Pre-Configuration**: Added `firebase.json` and `.firebaserc` targeting `selahwordapp.web.app`.
- **Comprehensive Documentation Suite**:
  - [Next Version Timestamp Roadmap: timestamps_and_verses_and_passages.md](timestamps_and_verses_and_passages.md)
  - [Mobile App Store Deployment Guide: mobile_deployment.md](mobile_deployment.md)
  - [Linktree Social & Routing Strategy: linktree_plan.md](linktree_plan.md)
  - [Supabase Migration Guide: migrate_to_supabase.md](migrate_to_supabase.md)
  - [Appwrite Migration Guide: migrate_to_appwrite.md](migrate_to_appwrite.md)
  - [Flutter Flavors Configuration Guide: use_flavors.md](use_flavors.md)
  - [Feedback Channels Guide: feedback_mechanism.md](feedback_mechanism.md)
  - [Gemini Audio Memorization Specification: gemini_free_tier_listen_to_user_talk_and_see_if_they_said_it_right_feature.md](gemini_free_tier_listen_to_user_talk_and_see_if_they_said_it_right_feature.md)

### Changed
- Replaced deprecated color methods (`withOpacity`) with precision-preserving `.withValues(alpha: ...)`.
- Replaced deprecated `activeColor` with `activeThumbColor`.
- Improved dark aesthetic with deep indigo `#0F0E26` and gold amber `#FBBF24` palette.

---

## [0.1.0] - Baseline (Main Branch)

### Added
- Initial Riverpod 3.0 Scripture meditation prototype.
- Curated Scripture presets (Psalm 46:10, John 14:27, Colossians 1:9-12).
- Free verse text lookup via `bible-api.com`.
- Speech synthesis engine via `flutter_tts` with custom peaceful pacing (speech rate 0.38, pitch 0.95).
- Word-by-word karaoke text highlighting via TTS progress handler.
- Repetition controls (1x, 3x, 7x, ∞) and silent reflection gaps (2s, 4s, 7s, 12s).
- Session timer option (5m, 10m, 15m).
- Architectural roadmap card for FCBH Bible Brain integration.
