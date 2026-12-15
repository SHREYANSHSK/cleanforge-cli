# Changelog

All notable changes to the CleanForge CLI project are documented in this file.

## [1.0.0] - 2026-12-15

### Added
- Native stdio JSON-RPC 2.0 MCP server (`cleanforge mcp`, protocol `2024-11-05`) exposing `inspect_architecture`, `create_project`, `generate_feature`, `add_method`, and `remove_feature`.
- Self-update command (`cleanforge update`) powered by `pub_updater` with graceful offline error handling.
- `cleanforge method <feature_name> <method_name>` command for `package:analyzer` AST-based vertical-slice method evolution across Data, Domain, Presentation, DI, and Tests (`--return`, `--params`, `--http`, `--dry-run`, `--interactive`).
- `cleanforge feature` flags: `--tests` / `--no-tests` (default `true`), `--skip-existing`, and `--dry-run`.
- Paired unit test generation for `home` and added features.
- `AiRulesGenerator` to render stack-aware `CLAUDE.md`, `GEMINI.md`, `.cursor/rules/cleanforge.mdc`, and `.agents/skills/cleanforge/SKILL.md`.
- `cleanforge sync-rules [--force]` command to generate or refresh AI agent rule files from `cleanforge.yaml`.
- `--ai-rules` / `--no-ai-rules` flag on `cleanforge create` (default `true`).
- Structured `// TODO(ai):` logic anchors in `bricks/cleanforge_feature` templates and `MethodSliceGenerator`.
- Soft-freeze migration banner and CLI tip in `bricks/cleanforge` and `bricks/cleanforge_feature` when invoked outside `cleanforge_cli`.
- GitHub Actions CI (`.github/workflows/ci.yml`) and cross-platform native binary release workflow (`.github/workflows/release.yml`) for Linux, macOS (arm64 & x64), and Windows.
- MIT `LICENSE`, `CONTRIBUTING.md`, and complete MCP/CLI documentation in `README.md`.

### Changed
- Stored access tokens with `flutter_secure_storage` in `SecureStorageClient`.
- Suppressed `stdout` logging and update-check banners when running `cleanforge mcp` to keep the JSON-RPC stdio transport clean.

## [0.1.0] - 2026-12-12

### Added
- Standalone `cleanforge` Dart CLI with create, feature, remove, version, verbose, and completion support.
- Mason bundle wrappers for the `cleanforge` and `cleanforge_feature` bricks.
- Interactive project setup wizard for Flutter SDK, state, routing, HTTP, serialization, storage, error handling, and lean-domain choices.
- Architecture presets (`production`, `riverpod`, `rapid`), Flutter SDK pinning via `.fvmrc`, `cleanforge.yaml` persistence, scoped DI/route wiring, and exact `cleanforge remove` rollback.
