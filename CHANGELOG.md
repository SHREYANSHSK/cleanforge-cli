# Changelog

All notable changes to the CleanForge CLI project are documented in this file.

## [Unreleased]

### Added
- `cleanforge method <feature_name> <method_name>` command for AST-based vertical-slice method evolution across Data, Domain, Presentation, and Tests (`--return`, `--params`, `--http`, `--dry-run`, `--interactive`).
- `cleanforge feature` flags: `--tests` / `--no-tests` (default `true`), `--skip-existing`, and `--dry-run`.
- Paired unit test generation for `home` and added features.
- `AiRulesGenerator` to render stack-aware `CLAUDE.md`, `GEMINI.md`, `.cursor/rules/cleanforge.mdc`, and `.agents/skills/cleanforge/SKILL.md`.
- `cleanforge sync-rules [--force]` command to generate or refresh AI agent rule files from `cleanforge.yaml`.
- `--ai-rules` / `--no-ai-rules` flag on `cleanforge create` (default `true`).
- Structured `// TODO(ai):` logic anchors in `bricks/cleanforge_feature` templates and `MethodSliceGenerator`.

### Changed
- Stored access tokens with `flutter_secure_storage` in `SecureStorageClient`.

## [0.1.0] - 2026-12-12

### Added
- Standalone `cleanforge` Dart CLI with create, feature, remove, version, verbose, and completion support.
- Mason bundle wrappers for the `cleanforge` and `cleanforge_feature` bricks.
- Interactive project setup wizard for Flutter SDK, state, routing, HTTP, serialization, storage, error handling, and lean-domain choices.
- Architecture presets:
  - `production`: Cubit, GoRouter, Dio, Dart 3 serialization, Result handling.
  - `riverpod`: Riverpod, GoRouter, Dio, Freezed, Result handling.
  - `rapid`: GetX, GoRouter, Dio, Dart 3 serialization, lean domain, Result handling.
- Create flags for presets, Flutter SDK pinning, state management, router, HTTP client, serialization, local storage, error handling, lean domain, interactivity, project mode, package metadata, and conflict resolution.
- Flutter SDK support for `3.50.2`, `3.47.9`, `3.44.9`, and `system`.
- Dart SDK constraint mapping for pinned and system SDK choices.
- FVM detection and cached-version resolution.
- Persisted `cleanforge.yaml` configuration and legacy `.cleanforge/config.json` compatibility.
- Snake-case project and feature name validation.
- `cleanforge feature` scaffolding that reads project configuration silently.
- `cleanforge remove` with confirmation and `--force` support.
- Feature-scoped imports, routes, DI registrations, bindings, and API endpoint markers.
- Idempotent scoped wiring and exact feature rollback.
- Update checks through `pub_updater`.
- Mason hook dependency installation.

### Changed
- Expanded project generation beyond GetX-only templates with four state-management implementations.
- Added architecture-aware GoRouter and AutoRoute project output.
- Added HTTP and storage implementation variants.
- Updated CLI and brick documentation with supported features, presets, flags, configuration examples, test cases, and development steps.
- Rebuilt Mason Dart bundles after brick and variable changes.

### Fixed
- Rejects unsupported router values and invalid project or feature names.
- Detects projects without a `pubspec.yaml` before feature or removal operations.
- Safely strips exact feature marker blocks without affecting similarly named neighboring features.
- Handles malformed or unsupported `cleanforge.yaml` values with descriptive configuration errors.
- Supports clean feature removal from generated routes, DI, imports, and API endpoint files.
- Runs AutoRoute `build_runner` after feature removal when required.

### Test Coverage
- Command runner help, version, verbose, update, validation, and removal behavior.
- Preset and YAML configuration parsing and round trips.
- Flutter SDK and Dart constraint mapping.
- Interactive wizard selections.
- Scoped block injection, reinjection, stripping, and prefix-safe removal.
- Lifecycle rollback through create, feature, and remove operations.
- Scaffolding parity for generated feature files and wiring.
