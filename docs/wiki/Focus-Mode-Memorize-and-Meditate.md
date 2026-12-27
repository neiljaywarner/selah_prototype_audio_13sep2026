# Wiki: Focus Mode — Memorize-first and Meditate-first

> **Location**: `docs/wiki/Focus-Mode-Memorize-and-Meditate.md`  
> **Personas**: Mary Memorizer (`persona:memorizer`) and Mike Meditator (`persona:meditator`)  
> **Preview**: [https://selahword-pre.web.app](https://selahword-pre.web.app) · **Release notes**: [Selah v0.5.0 Preview](Selah-v0.5.0-Preview.md)  
> **Related issues**: [#190](https://github.com/neiljaywarner/selah_prototype_audio_13sep2026/issues/190), [#287](https://github.com/neiljaywarner/selah_prototype_audio_13sep2026/issues/287)

---

## Why this exists

A Wave 1 collaborator said she mainly wants Selah for **memorizing Scripture**, and the current meditation-first layout is not set up for that. Mike still needs the calm listening sanctuary. Focus Mode is a small MVP that lets each person keep the same passage player while changing what comes first.

**Default:** Meditate-first. Existing calm flows stay intact unless someone switches.

The choice is stored locally in `SharedPreferences` under `selah.focus_mode` and survives restarts.

---

## How to switch

1. Use the compact **Meditate-first / Memorize-first** control on the player, under My Passages.
2. Or open **Settings** and use the same Focus Mode control.

---

## Meditate-first (Mike Meditator)

Audio:
- Human narrator remains the preferred voice.
- Calm defaults: **3x** loop and a **4s** silent reflection gap.
- Continuous passage listening with karaoke highlighting.

Non-audio:
- Full scripture text stays readable.
- Memorize drills stay tucked away.

---

## Memorize-first (Mary Memorizer)

Audio:
- Loop-friendly defaults: **continuous ∞ loop** and **0s** gap so the selected passage repeats for practice.
- Narrator audio is still preferred.
- **TTS never starts on its own.** Unexpected speech is treated as a bug.

Non-audio:
- The passage card opens **Memorize this passage**.
- Recall controls:
  - **Full text**
  - **First letters** (`Love is patient` → `L___ i_ p______`)
  - **Hide words**
- Switching back to Meditate-first restores the full reading surface.

---

## What this MVP does not do yet

- Progressive occlusion that hides more words after each loop
- Spoken recitation checking
- A separate silent-only home screen
- Prayer Mode from the Mode Triad epic

Those stay on the later Dual-Persona / Mode Triad path. This MVP is the smallest useful split between Mary and Mike.

---

## Known issues in the v0.5.0 preview

- On a 390x844 phone screen, the Focus Mode bar pushes the large Play button just below the bottom edge. The smaller **Play** button beside the search field stays visible.
- In **First letters** mode, the trailing "(ESV)" tag is masked to "(E__)".
- Keyboard access for the Focus Mode and recall controls is in open pull request #301, which is included on the preview site but not yet merged to `main`.
