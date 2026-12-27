# 26 Dec 2026 Selah Session

## TL;DR
Focus Mode MVP: Meditate-first stays the default; Memorize-first adds verse-recall controls and loop-friendly audio without auto-starting TTS.

## Executive Summary
Wave 1 feedback said the current UX is meditation-first and awkward for Scripture memorization. This session adds a persisted Focus Mode with a player switcher and Settings control, plus simple first-letter / hide-words practice. Default remains Meditate-first so existing calm flows stay intact. Draft PR #298 review comments for apostrophe cueing, compact 2x text scale, and Focus Mode write-failure consistency are addressed on the same branch.

## Mini-Milestones Table

| Milestone ID & Title | Scope / Description | Start Time | End Time | Status | Proof / Verification artifact |
|---|---|---|---|---|---|
| M1 Investigate player, prefs, audio | Inspect home, SharedPreferences, AudioMode, loop controls | 2026-12-26 03:42:00 | 2026-12-26 03:50:00 | COMPLETE | Code inspection of player, settings, prefs |
| M2 Failing Focus Mode tests | Unit + widget tests for persistence, switcher, TTS guard | 2026-12-26 03:50:00 | 2026-12-26 03:58:00 | COMPLETE | Tests failed because Focus Mode APIs were missing |
| M3 Implement Memorize/Meditate MVP | Persist mode, wire audio + visual behaviors | 2026-12-26 03:58:00 | 2026-12-26 04:00:00 | COMPLETE | Widget tests and browser pass on :8088 |
| M4 Verify and push branch | analyze, test, secret scan, push, no PR | 2026-12-26 04:00:00 | 2026-12-26 04:10:00 | COMPLETE | flutter analyze 0 errors/warnings; flutter test 311 passed; secret_scan clean |
| M5 Visual QA polish | Fix #295 mobile fold, #296 4s gap chip, #297 header version | 2026-12-26 04:43:00 | 2026-12-26 04:56:00 | COMPLETE | 390x844 browser pass; 317 tests green |
| M6 PR #298 review fixes | Apostrophes, 2x compact overflow, preference write failures, wiki wording | 2026-12-26 18:29:00 | 2026-12-26 18:37:00 | COMPLETE | flutter analyze 0 errors/warnings; flutter test 325 passed; secret_scan clean |

## Where We Are Right Now & Next 3 Priorities
Focus Mode review fixes are on `cursor/focus-mode-memorize-meditate-e454`. PR #298 stays in draft until the CodeRabbit slot opens. Keyboard Tab/Enter/Space items remain on follow-up issue #299.

1. Keep PR #298 in draft
2. Leave #299 keyboard accessibility for a later pass
3. Later: progressive occlusion and spoken recall from the Mode Triad epic

## FAQ
**Why Meditate-first as default?** Existing listeners and tests expect the calm 3x / 4s meditation flow.

**Does Memorize-first start TTS?** No. Narrator remains preferred, and TTS only starts after an explicit user action.

**Why keep internal apostrophes inside first-letter cues?** Words such as `don't` and `God's` should stay one cue (`d__'_`, `G__'_`) instead of restarting after the apostrophe.

## Troubleshooting Guide
If Focus Mode does not persist, confirm `selah.focus_mode` is written to SharedPreferences and that tests override `sharedPreferencesProvider`.

If a Focus Mode write returns false or throws, the notifier restores the previous mode and audio defaults.

## Appendix
- Branch: `cursor/focus-mode-memorize-meditate-e454`
- Issues: #190, #287, #295, #296, #297, #298, #299
- Labels already present: `persona:meditator`, `persona:memorizer`
- `flutter analyze --no-fatal-infos`: 0 errors, 0 warnings, 66 infos
- `flutter test`: 325 passed
- `dart run tool/secret_scan.dart`: clean
