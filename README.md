# cleanforge_cli

Standalone Dart CLI wrapping the `cleanforge` and `cleanforge_feature` Mason bricks for Clean Architecture Flutter scaffolding.

## Installation

```bash
dart pub global activate --source path .
```

## Usage

### Create a new project

Run the interactive setup wizard:

```bash
cleanforge create my_app
```

Or use a preset shortcut (`production`, `riverpod`, `rapid`) with optional SDK pinning:

```bash
cleanforge create my_app \
  --preset production \
  --flutter-version 3.50.2 \
  --no-interactive
```

Available presets:

| Preset | State | Router | HTTP | Serialization | Storage | Error Handling | Lean Domain |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `production` | `cubit` | `go_router` | `dio` | `dart3` | `none` | `result` | `false` |
| `riverpod` | `riverpod` | `go_router` | `dio` | `freezed` | `none` | `result` | `false` |
| `rapid` | `getx` | `get_router` | `dio` | `dart3` | `none` | `result` | `true` |

Key `create` options:

- `--preset` (`-p`): `production` | `riverpod` | `rapid`
- `--flutter-version`: `3.50.2` (Dart `^3.14.0`) | `3.47.9` (Dart `^3.13.0`) | `3.44.9` (Dart `^3.12.0`) | `system`
- `--state` / `--state-management` (`-s`): `cubit` | `bloc` | `riverpod` | `getx`
- `--router`: `go_router` | `get_router` | `auto_route`
- `--http`: `dio` | `http`
- `--serialization`: `dart3` | `freezed` | `json_serializable`
- `--local-storage`: `none` | `shared_preferences` | `hive_ce`
- `--error-handling`: `result` | `fpdart`
- `--lean` / `--no-lean`: Omit or include domain UseCase classes
- `--interactive` / `--no-interactive`: Toggle interactive wizard when `--preset` is omitted
- `--mode` (`-m`): `new_project` | `existing_project`
- `--package-name`, `--org` (`-o`), `--description` (`-d`), `--on-conflict` (`overwrite` | `skip` | `prompt` | `append`)

`cleanforge create` writes `cleanforge.yaml` (and `.fvmrc` when `flutter_version != system`) in the project root, and uses `fvm flutter` automatically when `fvm` is available on `PATH`.

### Scaffold a feature

Reads `cleanforge.yaml` silently (falling back to default GetX settings for legacy projects without `cleanforge.yaml`):

```bash
cd my_app
cleanforge feature orders
```

Optional flags:

- `--name` (`-n`): Feature name (`snake_case`)
- `--lean` / `--no-lean`: Override `lean_domain` for this feature

All auto-wired imports, routes, DI bindings, and endpoints are wrapped in idempotent, feature-scoped markers:

```dart
// [CLEANFORGE:orders:START]
...
// [CLEANFORGE:orders:END]
```

### Remove a feature

Delete a feature module (`lib/features/<feature>/` and `test/features/<feature>/` if present), strip all `// [CLEANFORGE:<feature>:START/END]` wiring blocks under `lib/`, and run `dart format` on modified files:

```bash
cleanforge remove orders
```

Pass `--force` (`-f`) to skip the confirmation prompt.

### Global options

- `--version` (`-v`): Print the current CLI version.
- `--verbose`: Enable verbose logging, including Mason hook output.

## Development

Install dependencies and rebuild Mason Dart bundles after modifying bricks:

```bash
dart pub get
dart run tool/build_bundles.dart
```

Run static analysis and tests:

```bash
dart analyze --fatal-infos
dart test
```

Run individual test suites:

```bash
dart test test/config/cleanforge_config_test.dart
dart test test/wiring/scoped_wiring_test.dart
dart test test/command_runner_test.dart
dart test test/integration/lifecycle_rollback_test.dart
dart test test/integration/scaffolding_parity_test.dart
```
