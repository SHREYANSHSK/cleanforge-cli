# Contributing to CleanForge CLI

Thank you for your interest in contributing to `cleanforge_cli`! Every bug report, documentation improvement, template fix, and feature PR helps make Clean Architecture Flutter scaffolding better for everyone.

Before getting started, please review our [Code of Conduct](CODE_OF_CONDUCT.md), skim the [Architecture Overview](docs/architecture.md), and browse [Good First Issues](https://github.com/SHREYANSHSK/cleanforge-cli/labels/good%20first%20issue) if you are looking for a place to start.

## Local Development Setup

1. **Dart SDK**: Install Dart SDK `^3.4.0` (matching `pubspec.yaml`).
2. **Flutter / FVM (for integration & stack verification)**: Some integration tests and `tool/verify_stacks.dart` invoke Flutter. Ensure `flutter` is on your `PATH`, or use FVM for the pinned versions (`3.50.2`, `3.47.9`, `3.44.9`).
3. **Clone and fetch dependencies**:
   ```bash
   git clone https://github.com/SHREYANSHSK/cleanforge-cli.git
   cd cleanforge-cli
   dart pub get
   ```
4. **Optional local global activation**: To test the `cleanforge` binary from anywhere on your machine:
   ```bash
   dart pub global activate --source path .
   ```
5. **Mason CLI (only when modifying bricks)**:
   ```bash
   dart pub global activate mason_cli
   ```

## Critical Rule: Brick Bundling

Whenever you edit **any** file, template, `brick.yaml`, or hook inside `bricks/cleanforge/` or `bricks/cleanforge_feature/`, you **must** recompile the bundled Dart files and commit the regenerated output in `lib/src/bundles/`:

```bash
dart run tool/build_bundles.dart
```

This script analyzes the brick hooks, runs `mason bundle` to regenerate `lib/src/bundles/cleanforge_bundle.dart` and `lib/src/bundles/cleanforge_feature_bundle.dart`, formats them, and analyzes the generated bundles. See [Bricks & Bundling](docs/bricks-and-bundling.md) for details.

## Repository Layout

```text
cleanforge_cli/
├── bin/cleanforge.dart                  # CLI entrypoint
├── lib/
│   ├── cleanforge_cli.dart              # Package library export
│   └── src/
│       ├── command_runner.dart          # CleanforgeCommandRunner
│       ├── version.dart                 # CLI version constant
│       ├── ai/ai_rules_generator.dart   # Stack-aware AI rule & SKILL.md generator
│       ├── ast/                         # package:analyzer AST injection helpers
│       ├── bundles/                     # Compiled Mason bundles (generated)
│       ├── commands/                    # create, feature, method, remove, sync-rules, mcp, update
│       ├── config/cleanforge_config.dart# cleanforge.yaml schema, presets & validation
│       ├── generators/                  # MethodSliceGenerator
│       ├── mcp/                         # Stdio JSON-RPC 2.0 server & config installer
│       ├── utils/                       # DartToolRunner, FlutterSdkManager, validators
│       └── wiring/scoped_wiring.dart    # Reversible marker-based DI/route/endpoint wiring
├── bricks/
│   ├── cleanforge/                      # Project starter Mason brick & hooks
│   └── cleanforge_feature/              # Feature slice Mason brick & hooks
├── tool/
│   ├── build_bundles.dart               # Compiles bricks/ into lib/src/bundles/
│   └── verify_stacks.dart               # Verifies architecture stack matrix
├── test/                                # Unit & integration tests
└── docs/                                # Contributor documentation
```

## Branching & Conventional Commits

Create a focused branch from `main`:

- `feat/<slug>` — new features, stacks, commands, or MCP tools
- `fix/<slug>` — bug fixes
- `docs/<slug>` — documentation updates
- `chore/<slug>` — maintenance, tooling, or dependency updates

Use **Conventional Commits** for commit messages and PR titles (enforced by `.github/workflows/pr-title.yml`):

- `feat:` — new user-facing capability
- `fix:` — bug fix
- `docs:` — documentation-only change
- `refactor:` — code change that neither fixes a bug nor adds a feature
- `test:` — adding or updating tests
- `chore:` — tooling, build, or maintenance
- `ci:` — CI workflow updates

## Local Verification Checklist

Before opening a pull request, run these checks (matching `.github/workflows/ci.yml`):

1. Recompile Mason bundles (if anything under `bricks/` changed):
   ```bash
   dart run tool/build_bundles.dart
   ```
2. Verify formatting:
   ```bash
   dart format --output=none --set-exit-if-changed .
   ```
3. Run static analysis:
   ```bash
   dart analyze --fatal-infos
   ```
4. Run unit and integration tests:
   ```bash
   dart test
   ```
5. Verify the architecture stack matrix (when touching templates, wiring, AST, or config):
   ```bash
   dart run tool/verify_stacks.dart
   ```
6. Check package publishing (for changes affecting `pubspec.yaml`, assets, or exported APIs):
   ```bash
   dart pub publish --dry-run
   ```

## MCP & CLI Engineering Rules

- **Keep `stdout` clean in MCP mode**: Never write logs, progress output, or `print()` statements to `stdout` during stdio `cleanforge mcp` execution. `stdout` is strictly reserved for JSON-RPC 2.0 frames; write diagnostics to `stderr` only.
- **Keep layers in sync**: Any change to supported stacks or project layout must be reflected consistently in `CleanforgeConfig` (`cleanforge.yaml`), `AiRulesGenerator`, and the brick templates.
- **Prefer AST edits over regexes**: Use `package:analyzer` (`AstCodeInjector` / `MethodSliceGenerator`) for Day-2 code injection rather than brittle regex replacements.
- **Reuse existing services**: MCP tools and CLI commands should delegate to the same underlying generators and commands rather than duplicating scaffolding logic.
- **No secrets**: Never commit API keys, tokens, credentials, or local absolute paths.
