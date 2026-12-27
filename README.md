# Selah

Selah is an early-beta app for listening to Scripture with intentional silent pauses between repeats for meditation.

## Try it

- **Live site:** [https://selahword.web.app](https://selahword.web.app) (currently v0.4.1+53)
- **Preview site:** [https://selahword-pre.web.app](https://selahword-pre.web.app) (v0.5.0+54, including Focus Mode)

The preview is a separate Firebase Hosting site, so it can be reviewed without changing the live site.

## What works today

- **ESV human narration** by David Cochran Heath (single verses and verse ranges).
- **Pause and repeat** with a gentle silence gap for quiet reflection.
- **My Passages** local bookmarks preserving exact verse ranges.
- **Passage sharing** so a friend can open the same passage without an account. The share message includes the verse text.
- **Focus Mode (v0.5.0)**: **Meditate-first** (default) keeps calm listening and reading. **Memorize-first** opens **Memorize this passage** with **Full text**, **First letters**, and **Hide words**. The choice is remembered on the device.
- **Popular** passages the community has meditated on.

## Early beta

This is an early beta. Expect occasional bugs or rough edges. Feedback is welcome via the in-app feedback button. A modular v1.0 rebuild (published as Forgejo packages + embeddable meditation view) is underway at [https://github.com/neiljaywarner/selah](https://github.com/neiljaywarner/selah).

## Licensing

Scripture quotations and audio are from the ESV® Bible (The Holy Bible, English Standard Version®), copyright © 2001 by Crossway, a publishing ministry of Good News Publishers. Used by permission. All rights reserved. Usage is governed by the ESV API terms at [https://www.esv.org](https://www.esv.org).

---

## 🔑 Environment Variables & API Keys

Selah requires API keys injected at compile-time via `--dart-define`:

- `API_BIBLE_KEY`: API.Bible access key for fetching REST audio streams and text passages.
- `APTABASE_KEY`: App analytics key for Aptabase telemetry.
- `ESV_API_KEY`: Crossway ESV API token for single-verse and verse-range lookup. Chapter audio stays on API.Bible. Export it from `~/.zshrc` or a GitHub Actions secret named `ESV_API_KEY`. Never commit the value.

Crossway's free tier allows 5,000 queries/day, 1,000/hour, and 60/minute, with at most 500 verses per request. A range such as `1 Cor 13:4-7` is one request per verse. Ranges longer than 60 verses are not split, so a pasted chapter cannot spend the whole minute budget.

---

## 🚀 Running & Building the App

### 1. Web (Local Development & Chrome)
```bash
flutter run -d chrome \
  --dart-define=API_BIBLE_KEY=$API_BIBLE_KEY \
  --dart-define=APTABASE_KEY=$APTABASE_KEY \
  --dart-define=ESV_API_KEY=$ESV_API_KEY
```

### 2. Android (Physical Device or Emulator)
```bash
flutter run -d <android-device-id> \
  --dart-define=API_BIBLE_KEY=$API_BIBLE_KEY \
  --dart-define=APTABASE_KEY=$APTABASE_KEY \
  --dart-define=ESV_API_KEY=$ESV_API_KEY
```

### 3. iOS (Simulator or Physical iPhone)
```bash
flutter run -d <ios-device-id> \
  --dart-define=API_BIBLE_KEY=$API_BIBLE_KEY \
  --dart-define=APTABASE_KEY=$APTABASE_KEY \
  --dart-define=ESV_API_KEY=$ESV_API_KEY
```

---

## 📦 Production Release Commands

### Web Release Build
```bash
flutter build web --release \
  --dart-define=API_BIBLE_KEY=$API_BIBLE_KEY \
  --dart-define=APTABASE_KEY=$APTABASE_KEY \
  --dart-define=ESV_API_KEY=$ESV_API_KEY
```
*Output: `build/web/`*

### Firebase Hosting Preview Channels (Staging)
Test and preview web changes on ephemeral, temporary URLs without impacting live production users:
```bash
firebase hosting:channel:deploy preview_name
```
See the complete [Preview Channels Guide](README_PREVIEW_CHANNELS.md) and [Wiki Entry](docs/wiki/Firebase-Hosting-Preview-Channels.md).

### Firebase Hosting Production Deployment
```bash
firebase deploy --only hosting
```
*Live at: [https://selahword.web.app](https://selahword.web.app)*

### Codemagic CI/CD Build & Deploy
Automated Web PWA and Android APK deployment pipelines are documented in the [Codemagic Deployment Guide](docs/CODEMAGIC_DEPLOYMENT.md), outlining build environments, code signing, and secret groups.



### Android App Bundle (Google Play)
```bash
flutter build appbundle --release \
  --dart-define=API_BIBLE_KEY=$API_BIBLE_KEY \
  --dart-define=APTABASE_KEY=$APTABASE_KEY \
  --dart-define=ESV_API_KEY=$ESV_API_KEY
```
*Output: `build/app/outputs/bundle/release/app-release.aab`*

### iOS Archive / IPA (App Store & TestFlight)
```bash
flutter build ipa --release \
  --dart-define=API_BIBLE_KEY=$API_BIBLE_KEY \
  --dart-define=APTABASE_KEY=$APTABASE_KEY \
  --dart-define=ESV_API_KEY=$ESV_API_KEY
```
*Output: `build/ios/archive/Runner.xcarchive` and `build/ios/ipa/selah.ipa`*

---

## 🛠️ IDE Run Configurations

### VS Code
A launch configuration is pre-configured in `.vscode/launch.json`. Ensure `API_BIBLE_KEY`, `APTABASE_KEY`, and `ESV_API_KEY` are exported in your terminal environment or `.zshrc`. GitHub Actions preview builds read the same names from repository secrets.

### Android Studio / IntelliJ
Add `--dart-define=API_BIBLE_KEY=$API_BIBLE_KEY --dart-define=APTABASE_KEY=$APTABASE_KEY --dart-define=ESV_API_KEY=$ESV_API_KEY` to your Run/Debug Configuration's **Additional run args**.

---

## 🧪 Testing

Run the full unit test suite:
```bash
flutter test
```

The suite lives in `test/unit/`, `test/widget/`, and `test/features/` and covers, among other areas:
- Bible canon bounds and reference parsing.
- Passage sharing links and share messages.
- Focus Mode defaults and saved preferences.
- Screen-reader labels for the narrator badge and range chips.
- Secret scanning.

Check formatting at 100 columns and run static analysis before opening a pull request:
```bash
dart format --line-length 100 --set-exit-if-changed .
flutter analyze
dart run tool/secret_scan.dart
```

Maestro flows for Android and web live in `.maestro/`. Web flows are marked with a `url` so Maestro uses a browser.

---

## 🗺️ Strategic Roadmap
- **[v0.3.0 Release Roadmap](ROADMAP_v0.3.0.md)**: Walking and driving mode with lockscreen controls, curated verse excerpts (`PassageExcerpt`), community voting, direct Doorbell.io feedback, and ESV narrator integration.
- **[Focus Mode: Memorize-first and Meditate-first](docs/wiki/Focus-Mode-Memorize-and-Meditate.md)**: How the two Focus Mode choices behave.
- **[Changelog](CHANGELOG.md)**: Release notes, including v0.5.0 and known issues.

---

## ⚠️ Git & Workflow Rules (Strictly Enforced)
- **Zero Direct Pushes to `main`**: `main` is protected. All changes MUST be developed on dedicated branches and merged via Pull Requests audited by the PR Triage Skill.
- **Ticket-Driven Development**: Every task, bug fix, or feature MUST be tracked by an active GitHub issue (`#<ticket-id>`).
- **Ticket-Named Branches**: Create branches using the ticket pattern: `feat/#<ticket-id>-<slug>` or `fix/#<ticket-id>-<slug>`.
- **Conventional Commits with Ticket Scope**: Commit messages MUST include the ticket number in their scope:
  - `feat(#<ticket>): <imperative summary>`
  - `fix(#<ticket>): <imperative summary>`
  - `docs(#<ticket>): <imperative summary>`
  - `test(#<ticket>): <imperative summary>`

---

## 🤖 AI Skills & Automation Runbooks
Custom AI developer workflows and skills located in `.agents/skills/`:
- **[PR CodeRabbit Triage & Merge Skill](.agents/skills/pr-coderabbit-triage-and-merge/README.md)**: Automated runbook and CLI scripts (`triage_pr_comments.py`, `defer_comments_to_issues.py`) to systematically audit review findings, resolve critical blockers, defer non-critical items into tracked GitHub issues, and safely merge pull requests.

---

## 📄 License & Credits
- **Audio & Scripture**: [API.Bible](https://api.bible) (BSB & WEB translations).
- **Text-to-Speech**: `flutter_tts` engine with custom peaceful pacing.
- **Architecture**: CodeWithAndrea Feature-First Riverpod 3.0 layout.
