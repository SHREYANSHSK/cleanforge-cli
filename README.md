# CleanForge CLI

CleanForge is a standalone Dart CLI that wraps the `cleanforge` and `cleanforge_feature` Mason bricks. It creates Clean Architecture Flutter projects and adds or removes feature modules with state, routing, HTTP, storage, serialization, and error-handling choices applied consistently.

## Features

- Interactive project setup or fully non-interactive presets.
- Selectable Flutter targets (`ios`, `android`, `web`, `linux`, `macos`, `windows`), defaulting to iOS and Android.
- Clean Architecture project structure under `lib/app`, `lib/common`, `lib/features`, and `lib/routes`.
- Cubit, Bloc, Riverpod, or GetX presentation variants.
- GoRouter or AutoRoute routing.
- Dio or HTTP clients.
- Dart 3, Freezed, or `json_serializable` model strategies.
- Shared Preferences or Hive CE storage.
- Access tokens stored with `flutter_secure_storage`, independently of the selected local-storage backend.
- Result or `fpdart` error handling.
- Optional lean domain mode without UseCase classes.
- Persisted `cleanforge.yaml` configuration and FVM SDK pinning.
- Feature-scoped, idempotent route, DI, import, and API wiring.
- Safe feature removal that deletes feature files and strips only that feature's scoped wiring.
- AST-based vertical-slice method evolution (`cleanforge method`) across Data, Domain, Presentation, and Tests.
- Paired unit test generation for `home` and added features.
- Stack-aware AI coding agent guardrails (`CLAUDE.md`, `GEMINI.md`, `.cursor/rules/cleanforge.mdc`, `.agents/skills/cleanforge/SKILL.md`) via `cleanforge create` and `cleanforge sync-rules`, plus `// TODO(ai):` anchors in generated slices.

## Installation

Activate the package from the repository:

```bash
dart pub global activate --source path .
```

Verify the executable:

```bash
cleanforge --version
```

Prerequisites:

- Dart SDK `^3.4.0`.
- Flutter when creating a new Flutter project or running generated app commands.
- Mason hook dependencies are installed automatically by the CLI.

## Create a project

Interactive setup:

```bash
cleanforge create my_app
```

Preset shortcut:

```bash
cleanforge create my_app --preset production --flutter-version 3.50.2 --no-interactive
```

### Presets

| Preset | State | Router | HTTP | Serialization | Storage | Error handling | Lean domain |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `production` | `cubit` | `go_router` | `dio` | `dart3` | `none` | `result` | `false` |
| `riverpod` | `riverpod` | `go_router` | `dio` | `freezed` | `none` | `result` | `false` |
| `rapid` | `getx` | `go_router` | `dio` | `dart3` | `none` | `result` | `true` |

### Create flags

| Flag | Allowed values | Description |
| :--- | :--- | :--- |
| `--preset`, `-p` | `production`, `riverpod`, `rapid` | Applies an architecture preset before explicit overrides. |
| `--flutter-version` | `3.50.2`, `3.47.9`, `3.44.9`, `system` | Pins the Flutter SDK or uses the system SDK. |
| `--state`, `--state-management`, `-s` | `cubit`, `bloc`, `riverpod`, `getx` | Chooses presentation state management. |
| `--router` | `go_router`, `auto_route` | Chooses routing. |
| `--http` | `dio`, `http` | Chooses the HTTP client. |
| `--serialization` | `dart3`, `freezed`, `json_serializable` | Chooses model serialization. |
| `--local-storage` | `none`, `shared_preferences`, `hive_ce` | Chooses local storage. |
| `--error-handling` | `result`, `fpdart` | Chooses the error abstraction. |
| `--lean` / `--no-lean` | Boolean | Omits or includes domain UseCase classes. |
| `--ai-rules` / `--no-ai-rules` | Boolean | Generates or skips AI agent rule files (default: `true`). |
| `--interactive` / `--no-interactive` | Boolean | Controls the setup wizard when no preset is supplied. |
| `--yes`, `-y` | Boolean | Explicitly overrides an existing project folder without prompting. |
| `--mode`, `-m` | `new_project`, `existing_project` | Creates a folder or adds CleanForge to an existing project. |
| `--package-name` | String | Overrides the package name used in imports. |
| `--org`, `-o` | String | Organization used by `flutter create`; default `com.example`. |
| `--description`, `-d` | String | Project description; default is a standard Clean Architecture description. |
| `--platforms` | Comma-separated: `ios`, `android`, `web`, `linux`, `macos`, `windows` | Flutter targets to generate. Default: `ios,android`. |
| `--on-conflict` | `overwrite`, `skip`, `prompt`, `append` | Controls Mason file conflicts. Default: `overwrite`. |

Access tokens are always stored with `flutter_secure_storage`. The `--local-storage` option selects storage for other local data and does not change token storage.

Project names must match `^[a-z][a-z0-9_]*$`.
If the target project folder already exists, CleanForge prompts to override its generated files, choose another project name, or cancel. Non-interactive runs stop with an error instead of overwriting unless `--yes` is supplied.
When `--platforms` is omitted, interactive runs prompt for target platforms with iOS and Android selected by default. Non-interactive runs use those defaults without prompting.

The generated project contains `cleanforge.yaml` at its root. It also contains `.fvmrc` for pinned SDK versions. Dart SDK constraints are derived as follows:

| Flutter version | Dart constraint |
| :--- | :--- |
| `3.50.2` | `^3.14.0` |
| `3.47.9` | `^3.13.0` |
| `3.44.9` | `^3.12.0` |
| `system` | `^3.12.0` |

When FVM is available and the selected version is cached, the CLI uses `fvm flutter`; otherwise it uses `flutter` from `PATH`.

## Add a feature

Run from the generated Flutter project root:

```bash
cd my_app
cleanforge feature orders
# Equivalent name option:
cleanforge feature --name orders
```

Feature names must be snake_case.

| Flag | Description |
| :--- | :--- |
| `--name`, `-n` | Feature name; alternative to the positional argument. |
| `--lean` / `--no-lean` | Overrides `lean_domain` for this feature. |
| `--tests` / `--no-tests` | Generates paired unit tests for the feature (default: `true`). |
| `--skip-existing` | Does not overwrite existing files in the feature directory. |
| `--dry-run` | Previews files and wiring changes without writing to disk. |

Feature generation reads `cleanforge.yaml` automatically. It falls back to `.cleanforge/config.json`, then `pubspec.yaml`, and only uses GetX defaults when no CleanForge configuration exists.

Generated files include:

```text
lib/features/<feature>/
  data/datasources/
  data/models/
  data/repositories/
  domain/entities/
  domain/repositories/
  domain/usecases/       # omitted in lean mode
  presentation/          # selected state-management variant
test/features/<feature>/ # generated by default (omit with --no-tests)
```

The post-generation hook updates routes, imports, Cubit/Bloc DI registrations, GetX bindings, and API endpoints. Blocks are idempotent and feature-scoped:

```dart
// [CLEANFORGE:orders:START]
// feature-specific generated wiring
// [CLEANFORGE:orders:END]
```

Freezed, `json_serializable`, Riverpod, and AutoRoute configurations trigger `build_runner`.

## Add a method

Add a vertical-slice method across Data, Domain, Presentation, and Tests using AST evolution:

```bash
cleanforge method orders fetchOrders --return "List<Order>" --params "String userId, int page"
```

In PowerShell on Windows, use `--%` so the batch launcher passes generic types such as `List<Order>` through unchanged:

```powershell
cleanforge --% method orders fetchOrders --return "List<Order>" --params "String userId, int page"
```

| Flag | Description |
| :--- | :--- |
| `--return`, `-r` | Return type of the method (e.g. `List<Order>`, `Order`, `bool`, `void`). |
| `--params`, `-p` | Comma-separated parameters (e.g. `"String userId, int page"`). |
| `--http` | HTTP verb override (`get`, `post`, `put`, `patch`, `delete`). |
| `--dry-run` | Previews planned AST edits without writing to disk. |
| `--interactive` / `--no-interactive` | Prompts for return type when `--return` is omitted (default: `true`). |

## Sync AI agent rules

Generate or refresh stack-aware AI coding agent rule files (`CLAUDE.md`, `GEMINI.md`, `.cursor/rules/cleanforge.mdc`, and `.agents/skills/cleanforge/SKILL.md`) from `cleanforge.yaml`:

```bash
cleanforge sync-rules
cleanforge sync-rules --force
```

| Flag | Description |
| :--- | :--- |
| `--force`, `-f` | Overwrite existing AI agent rule files without prompting. |

Generated feature slices and `cleanforge method` edits also include structured `// TODO(ai):` anchors in Entities, Models, DataSources, Pages, and unit tests.

## Remove a feature

```bash
cleanforge remove orders
```

Use `--force` to skip confirmation:

```bash
cleanforge remove orders --force
```

Removal deletes `lib/features/<feature>/` and `test/features/<feature>/` when present. It strips matching `CLEANFORGE:<feature>` blocks from all Dart files under `lib/`, formats modified files, and runs `build_runner` after removal for AutoRoute projects.

## Global flags

| Flag | Description |
| :--- | :--- |
| `--help`, `-h` | Displays command usage. |
| `--version`, `-v` | Prints the CLI version. |
| `--verbose` | Enables verbose logger output. |
| `completion` | Prints shell completion support through the completion command runner. |

## Example configuration

```yaml
flutter_version: "3.50.2"

architecture:
  state: cubit
  router: go_router
  http: dio
  serialization: dart3
  local_storage: none
  error_handling: result
  lean_domain: false

ai:
  generate_rules: true
```

## Test cases

The test suite covers:

- CLI usage, version, verbose mode, missing arguments, invalid names, and update checks.
- Preset construction and override behavior.
- Flutter-to-Dart SDK mapping.
- `cleanforge.yaml` parsing, validation, round trips, and invalid enum detection.
- Mason variables and derived template booleans.
- Interactive wizard choices.
- Feature validation outside project roots.
- Removal confirmation and missing-feature behavior.
- Scoped block injection, reinjection, exact feature stripping, and prefix-safe neighboring feature preservation.
- Nested directory block removal.
- Create -> feature -> remove lifecycle and scoped wiring rollback.
- Generated feature file and route/DI/endpoint parity.
- AST-based vertical-slice method evolution across Data, Domain, Presentation, and Tests.
- Stack-aware AI rule generation, `sync-rules`, `--no-ai-rules`, and `// TODO(ai):` anchor syntax validation.

## Development

Install CLI and test dependencies:

```bash
dart pub get
```

After changing Mason brick files or variables, rebuild the checked-in Dart bundles:

```bash
dart run tool/build_bundles.dart
```

Format and analyze the CLI:

```bash
dart format .
dart analyze --fatal-infos
```

Run the complete test suite:

```bash
dart test
```

Run focused suites:

```bash
dart test test/config/cleanforge_config_test.dart
dart test test/wiring/scoped_wiring_test.dart
dart test test/command_runner_test.dart
dart test test/integration/lifecycle_rollback_test.dart
dart test test/integration/scaffolding_parity_test.dart
dart test test/ai/ai_rules_generator_test.dart
dart test test/integration/ai_guardrails_test.dart
```

Brick documentation:

- [`cleanforge` brick](bricks/cleanforge/README.md)
- [`cleanforge_feature` brick](bricks/cleanforge_feature/README.md)
