> **Migration Notice (Soft-Freeze):** Standalone BrickHub templates are in maintenance mode.
> For the full experience—including interactive stack wizards, `cleanforge.yaml`, `cleanforge method` AST evolution, AI agent rule sync, and native MCP server support—install **`cleanforge_cli`**:
> ```bash
> dart pub global activate cleanforge_cli
> cleanforge create my_app
> ```

# cleanforge Brick

This brick scaffolds a Clean Architecture Flutter project and writes the configuration consumed by later feature additions.

## Features

- Generates `lib/app`, `lib/common`, `lib/features/home`, `lib/routes`, and paired unit tests under `test/features/home`.
- Generates a selected presentation variant: Cubit, Bloc, Riverpod, or GetX.
- Selects GoRouter or AutoRoute.
- Selects Dio or HTTP and one serialization strategy.
- Selects no storage, Shared Preferences, or Hive CE.
- Uses Material 3 light/dark `ColorScheme`s, semantic hex `AppColors`, 4pt–8pt `AppSizes`/`AppGaps`, and `AppTextStyles` (no `flutter_screenutil`).
- Uses UI-free `DioClient`/`HttpClient` (normalizing `DioException` and throwing `NoInternetException`), UI-free state controllers, immutable entities/failures/results with value equality, precompiled `Validators`, and `kDebugMode`-guarded `Log`.
- Stores access tokens with `flutter_secure_storage`, independently of the selected local-storage backend.
- Selects Result or `fpdart` error handling.
- Supports lean domain generation by omitting UseCase classes.
- Writes `cleanforge.yaml` and `.cleanforge/config.json` (and AI agent rule files when enabled via `cleanforge create` / `cleanforge sync-rules`).
- Writes `.fvmrc` for pinned Flutter SDKs.
- Maps Flutter versions to Dart SDK constraints.
- Runs `flutter pub get`, optional `build_runner`, `dart fix --apply`, and `dart format .` during post-generation.

## Presets

| Preset | State | Router | HTTP | Serialization | Storage | Error handling | Lean |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `production` | `cubit` | `go_router` | `dio` | `dart3` | `none` | `result` | `false` |
| `riverpod` | `riverpod` | `go_router` | `dio` | `freezed` | `none` | `result` | `false` |
| `rapid` | `getx` | `go_router` | `dio` | `dart3` | `none` | `result` | `true` |

Presets are supplied by `cleanforge_cli`; they are not separate Mason bricks.

## Variables

| Variable | Description | Default |
| :--- | :--- | :--- |
| `mode` | `new_project` or `existing_project` | `new_project` |
| `project_name` | Target folder or package name in snake_case | `""` |
| `package_name` | Package name for imports; CLI and hooks may detect it | `""` |
| `org` | Organization passed to `flutter create` | `com.example` |
| `description` | Flutter project description | `A new Flutter project using Clean Architecture` |
| `flutter_version` | `3.50.2`, `3.47.9`, `3.44.9`, or `system` | `3.50.2` |
| `dart_sdk_constraint` | Derived Dart SDK constraint | `^3.14.0` |
| `state` / `state_management` | `cubit`, `bloc`, `riverpod`, or `getx` | `cubit` |
| `router` | `go_router` or `auto_route` | `go_router` |
| `http` | `dio` or `http` | `dio` |
| `serialization` | `dart3`, `freezed`, or `json_serializable` | `dart3` |
| `local_storage` | `none`, `shared_preferences`, or `hive_ce` | `none` |
| `error_handling` | `result` or `fpdart` | `result` |
| `lean_domain` | Omits domain UseCase classes | `false` |
| `generate_rules` | Generates AI assistant rules | `true` |

Access tokens are always stored with `flutter_secure_storage`; `local_storage` applies to other local data.

## SDK mapping

| Flutter | Dart SDK constraint |
| :--- | :--- |
| `3.50.2` | `^3.14.0` |
| `3.47.9` | `^3.13.0` |
| `3.44.9` | `^3.12.0` |
| `system` | `^3.12.0` |

## CLI usage

```bash
cleanforge create my_app --preset production --flutter-version 3.50.2 --no-interactive
```

Add a custom configuration instead:

```bash
cleanforge create my_app \
  --state bloc \
  --router auto_route \
  --http http \
  --serialization json_serializable \
  --local-storage hive_ce \
  --error-handling fpdart \
  --no-interactive
```

When no preset or explicit interactive choices are used, non-interactive setup defaults to the production architecture values.

## Mason usage

```bash
mason make cleanforge --project_name my_app
```

Existing-project usage:

```bash
mason make cleanforge --mode existing_project --project_name .
```

The pre-generation hook validates the project name for new projects, creates the base Flutter project, derives template booleans, and writes `.cleanforge/config.json`. The post-generation hook removes unused presentation/router/DI/storage files and runs build and formatting steps.

## Development and test cases

Rebuild the brick bundle after edits:

```bash
dart pub get
dart run tool/build_bundles.dart
```

The relevant tests verify preset values, YAML round trips, invalid configuration values, Mason variables, SDK constraints, interactive wizard output, and create lifecycle behavior.
