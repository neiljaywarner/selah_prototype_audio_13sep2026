# Selah Scripture Audio Meditation — Release Checklist

This release checklist defines the mandatory quality gates, security audits, and platform verification steps before any release (e.g. `v0.2.4` / `v0.3.0` soft-launch, or `v0.4.0`) is deployed to production or Firebase Hosting.

---

## 1. Automated Quality & Static Analysis Gates
- [ ] **Static Analysis**: `flutter analyze` runs with **0 issues** found.
- [ ] **Test Suite**: `flutter test` passes **100% green** across all unit and widget tests.
- [ ] **Timestamp Regression Test**: `test/unit/curated_timestamps_validation_test.dart` passes:
  - All verse boundaries are strictly monotonic (`startMs < endMs`).
  - Speaking rates are within human bounds (1.0 to 5.2 words per second).
  - Matthew 11:28 starts at $\ge$ 250,000ms (BSB) / $\ge$ 235,000ms (WEB).
  - Romans 8:31 starts at $\ge$ 295,000ms (BSB) / $\ge$ 250,000ms (WEB).

---

## 2. Security & Zero-Secret Audit
- [ ] **Git History Audit**: Run `git log -S "API_BIBLE_KEY"` or inspect `git diff --staged` to verify no plaintext API keys, passwords, or tokens are introduced.
- [ ] **Environment Resolution**: All API keys (`API_BIBLE_KEY`, `APTABASE_KEY`, `POSTHOG_KEY`, `DOORBELL_API_KEY`) resolve safely via `String.fromEnvironment(..., defaultValue: 'REDACTED')`.
- [ ] **Ignored Files**: Confirm `google-services.json`, `GoogleService-Info.plist`, `.env*`, and keystores remain in `.gitignore`.

---

## 3. Copyright & Legal Licensing Verification
- [ ] **Visible Publisher Attribution**:
  - Player Card and Fullscreen player render visible attribution for API.Bible and publisher copyright.
  - Tapping the attribution banner displays the full `_LicensingAttributionSheet` modal.
- [ ] **Offline Caching Gate**:
  - Open translations (**BSB**, **WEB**) have bundled offline timestamp JSONs.
  - Proprietary translations (**NIV**) are NEVER cached or downloaded to disk; streaming is strictly ephemeral at runtime.

---

## 4. Multi-Platform Verification

### A. Android (Google Pixel 9a, Physical Device)
- [ ] Native ExoPlayer initializes without crashes.
- [ ] Curated chips (1 Cor 13, Matt 11, Rom 8, Psalm 23) play with sub-millisecond clipping.
- [ ] Repetition loops seek cleanly to `Duration.zero` without `Playlist must contain 1 UriAudioSource` exception.
- [ ] 4-second reflection gap pauses before repeating.

### B. Apple iOS (iOS Simulator)
- [ ] Audio session initializes and plays through system output.
- [ ] Layout conforms to safe area boundaries on notch / Dynamic Island devices.
- [ ] Touch targets meet accessibility minimums ($\ge 48 \times 48$ dp).

### C. Chrome Web PWA
- [ ] Web audio context resumes on first user tap.
- [ ] Responsive layout adapts smoothly from desktop window to mobile browser viewport.
- [ ] PWA manifest and service worker load without console errors.

---

## 5. Deployment Procedure: Firebase Web Hosting

Every web deploy **must** bump `pubspec.yaml` (`version: X.Y.Z+N`) and prepend a dated Keep a Changelog section in `CHANGELOG.md`. Preview is the default. Production requires an explicit confirm.

1. **Quality gates**:
   ```bash
   just check
   ```
2. **Dry-run the preview release** (prints the version bump, changelog diff, and deploy commands without writing or deploying):
   ```bash
   just release-dry-run
   ```
3. **Preview deploy** (`hosting:pre` → `selahword-pre` only):
   ```bash
   just release-pre
   ```
   Equivalent: `dart run tool/release.dart --bump patch --target pre`.
4. **Verify preview `version.json`**:
   Open [https://selahword-pre.web.app/version.json](https://selahword-pre.web.app/version.json) and confirm it matches `pubspec.yaml`. Smoke-test audio playback on Matthew 11:28–30 and karaoke verse highlighting.
5. **Production deploy** (only after preview QA; `hosting:prod` → `selahword`):
   ```bash
   just release-prod
   ```
   Equivalent: `dart run tool/release.dart --bump patch --target prod --confirm-prod`. `--target prod` without `--confirm-prod` is refused.
6. **Do not** use a bare `firebase deploy --only hosting` or `python3 scripts/release_and_deploy.py deploy-web` without `--prod`. Prefer `just release-pre` / `just release-prod`.
