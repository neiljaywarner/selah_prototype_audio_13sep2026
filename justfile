# Selah web release hygiene. Recipes call Dart scripts in tool/.
# Preview is the default deploy. Production requires an explicit confirm.

set shell := ["bash", "-euo", "pipefail", "-c"]

# Print available recipes
default:
    @just --list

# Secret scan, 100-column format check, analyze, and tests
check:
    dart run tool/secret_scan.dart
    dart format --output=none --set-exit-if-changed --line-length=100 .
    flutter analyze
    flutter test

# Bump pubspec.yaml and prepend CHANGELOG.md without building or deploying
bump level="patch":
    dart run tool/release.dart --bump {{level}} --bump-only

# Print the preview release plan without writing files or deploying
release-dry-run level="patch":
    dart run tool/release.dart --bump {{level}} --target pre --dry-run

# Bump, preflight, build web, and deploy hosting target pre (selahword-pre)
release-pre level="patch":
    dart run tool/release.dart --bump {{level}} --target pre

# Bump, preflight, build web, and deploy hosting target prod (selahword)
release-prod level="patch":
    dart run tool/release.dart --bump {{level}} --target prod --confirm-prod
