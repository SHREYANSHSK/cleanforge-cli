# cleanforge Brick

Mason brick for scaffolding a Clean Architecture Flutter project with persisted `cleanforge.yaml` configuration, optional `.fvmrc` Flutter SDK pinning, and mapped Dart SDK constraints.

## Features

- Generates Clean Architecture base structure (`lib/app/`, `lib/common/`, `lib/features/`, `lib/routes/`).
- Emits `cleanforge.yaml` in the project root with persisted architecture settings.
- Emits `.fvmrc` when `flutter_version != system` and resolves `fvm flutter` when the pinned version is cached locally.
- Maps `dart_sdk_constraint` in `pubspec.yaml` (`3.50.2` → `^3.14.0`, `3.47.9` → `^3.13.0`, `3.44.9` → `^3.12.0`, `system` → `^3.12.0`).

## Key Variables

| Variable | Description | Default |
| :--- | :--- | :--- |
| `mode` | `new_project` or `existing_project` | `new_project` |
| `project_name` | Target directory / project name (`snake_case`) | `""` |
| `package_name` | Package name for imports (auto-detected if empty) | `""` |
| `org` | Organization identifier | `com.example` |
| `description` | Project description | `A new Flutter project using Clean Architecture` |
| `flutter_version` | Pinned Flutter SDK (`3.50.2`, `3.47.9`, `3.44.9`, `system`) | `3.50.2` |
| `dart_sdk_constraint` | Dart SDK constraint written to `pubspec.yaml` | `^3.14.0` |
| `state` / `state_management` | `cubit`, `bloc`, `riverpod`, or `getx` | `cubit` / `getx` |
| `router` | `go_router`, `get_router`, or `auto_route` | `go_router` |
| `http` | `dio` or `http` | `dio` |
| `serialization` | `dart3`, `freezed`, or `json_serializable` | `dart3` |
| `local_storage` | `none`, `shared_preferences`, or `hive_ce` | `none` |
| `error_handling` | `result` or `fpdart` | `result` |
| `lean_domain` | Omit domain UseCase classes | `false` |
| `generate_rules` | Generate AI assistant rules | `true` |

## Usage

Recommended via `cleanforge_cli`:

```bash
cleanforge create my_app --preset production --flutter-version 3.50.2 --no-interactive
```

Or standalone via Mason:

```bash
mason make cleanforge --project_name my_app
```
