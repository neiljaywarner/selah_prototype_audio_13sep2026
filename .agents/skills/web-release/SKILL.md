---
name: web-release
description: >-
  Guides Selah web release hygiene: bump pubspec.yaml and CHANGELOG.md, deploy
  preview to selahword-pre by default, and require an explicit confirm before
  production selahword.
---

# Web Release Hygiene Skill

Use this skill whenever shipping the Selah Flutter web app, bumping the app
version, or deploying Firebase Hosting.

Android APK distribution stays in
[`android-release`](../android-release/SKILL.md). This skill is web-only.

---

## 1. Safety Rules

- Preview is the default. `just release-pre` deploys **only** `hosting:pre`
  (`selahword-pre`).
- Production is opt-in. `just release-prod` passes `--target prod --confirm-prod`.
  `tool/release.dart --target prod` refuses to run without `--confirm-prod`.
- A bare `firebase deploy --only hosting` is not the release path. Named targets
  keep preview from publishing `selahword`.
- Every deploy bumps `pubspec.yaml` `version: X.Y.Z+N` and prepends a dated
  Keep a Changelog section to `CHANGELOG.md`.
- Never commit or print API keys. Web builds read dart-defines from the
  environment and log values as hidden.
- Cloud agents must not run Firebase deploys.

Live URLs:

- Preview: [https://selahword-pre.web.app](https://selahword-pre.web.app)
- Production: [https://selahword.web.app](https://selahword.web.app)

---

## 2. Standard Commands

```bash
# Quality gates
just check

# Plan the preview release without writing files or deploying
just release-dry-run
dart run tool/release.dart --dry-run

# Bump version files only
just bump
just bump minor

# Preview deploy (default target)
just release-pre

# Production deploy (explicit confirm is baked into the recipe)
just release-prod
```

`tool/release.dart` flags:

- `--bump patch|minor|major|build` (default `patch`; build number always increments)
- `--min-build <int>` so the new build is at least that value (use a floor
  strictly greater than any live environment)
- `--bump-only` writes `pubspec.yaml` and `CHANGELOG.md` without building
- `--dry-run` prints planned actions and diffs
- `--note` / `--notes-file` supply changelog text; otherwise notes come from
  `git log` since the last changelog version entry
- `--target pre` (default) or `--target prod`
- `--confirm-prod` required with `--target prod`

---

## 3. Preflight Enforced On Deploy

For both preview and production, `tool/release.dart`:

1. Bumps `pubspec.yaml`, updates the player header version, and prepends `## [X.Y.Z+N] - YYYY-MM-DD` in `CHANGELOG.md`
2. Runs `dart run tool/secret_scan.dart`, `flutter analyze`, and `flutter test`
3. Runs `flutter build web --release`
4. Verifies `build/web/version.json` matches `pubspec.yaml`
5. Verifies `.firebaserc` maps `pre` only to `selahword-pre` and `prod` only to
   `selahword`
6. Runs `firebase deploy --only hosting:pre` or `firebase deploy --only hosting:prod`

---

## 4. Post-Deploy Verification

After `just release-pre`:

1. Open [https://selahword-pre.web.app/version.json](https://selahword-pre.web.app/version.json)
2. Confirm `version` and `build_number` match `pubspec.yaml`
3. Smoke-test Scripture layout, curated chip narrator playback, and pause labeling
4. Confirm production [https://selahword.web.app/version.json](https://selahword.web.app/version.json)
   is unchanged until `just release-prod`

`scripts/release_and_deploy.py deploy-web` refuses to publish production unless
`--prod` is passed. Prefer `just release-pre` / `just release-prod`.
