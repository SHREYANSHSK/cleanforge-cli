# cleanforge_cli

Standalone Dart CLI wrapping the `cleanforge` and `cleanforge_feature` Mason bricks for Clean Architecture Flutter scaffolding.

## Installation

```bash
dart pub global activate --source path .
```

## Usage

### Create a new project

```bash
cleanforge create my_app \
  --org com.example \
  --description "A Clean Architecture Flutter app" \
  --state-management getx
```

### Scaffold a feature inside an existing project

```bash
cd my_app
cleanforge feature auth
```

Or using `--name` / `-n`:

```bash
cleanforge feature --name user_profile
```

### Global options

- `--version` (`-v`): Print the current CLI version.
- `--verbose`: Enable verbose logging, including Mason hook output.

## Development

Rebuild Mason Dart bundles after modifying bricks:

```bash
dart run tool/build_bundles.dart
```

Run static analysis and tests:

```bash
dart analyze --fatal-infos
dart test
```
