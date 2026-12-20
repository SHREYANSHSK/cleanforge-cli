> **Migration Notice (Soft-Freeze):** Standalone BrickHub templates are in maintenance mode.
> For the full experience—including `cleanforge.yaml` auto-detection, `cleanforge method` AST evolution, reversible `cleanforge remove`, AI agent rule sync, and native MCP server support—install **`cleanforge_cli`**:
> ```bash
> dart pub global activate cleanforge_cli
> cleanforge feature my_feature
> ```

# cleanforge_feature Brick

This brick generates one Clean Architecture feature module and reversibly wires it into the project.

## Features

- Generates `data`, `domain`, and `presentation` layers under `lib/features/<feat>` and paired unit tests under `test/features/<feat>`.
- Adds local and remote datasources, models, repository implementations, entities, repository interfaces, and optional UseCases.
- Generates the presentation variant selected by `state`: Cubit, Bloc, Riverpod, or GetX.
- Wires routes and imports in `lib/routes/app_routes.dart` and `lib/routes/app_router.dart`.
- Wires Cubit/Bloc service-locator registrations.
- Wires GetX bindings when routing through GoRouter.
- Adds a scoped endpoint to `api_endpoints.dart`.
- Makes imports and registrations idempotent: rerunning the brick replaces matching scoped blocks instead of duplicating them.
- Supports exact rollback through `cleanforge remove <feature_name>`.
- Supports Day-2 evolution via `cleanforge method <feature> <method> --endpoint "/path/{id}" --params "String id"`.
- Generates UI-free state layers, datasources decoupled from Dio, and repositories mapping `NoInternetException` -> `NetworkFailure` and `isUnauthorized` -> `UnauthorizedFailure`.
- Embeds structured `// TODO(ai):` implementation anchors in Entities, Models, DataSources, and Pages.

## Variables

| Variable | Description | Default |
| :--- | :--- | :--- |
| `feat` | Feature name in snake_case, for example `orders` | `new_feature` |
| `project_name` | Package name detected from configuration or `pubspec.yaml` | `""` |
| `state` / `state_management` | `cubit`, `bloc`, `riverpod`, or `getx` | `getx` when legacy fallback |
| `router` | `go_router` or `auto_route` | `go_router` |
| `lean_domain` | Omits `domain/usecases` and adjusts DI constructors | `false` |
| `uses_build_runner` | Runs `build_runner` for supporting stacks | Derived |

The CLI supplies architecture variables from `cleanforge.yaml`. Standalone Mason users can supply variables directly or rely on the pre-generation hook's fallbacks.

## Configuration resolution

The hook resolves settings in this order:

1. Mason variables supplied to the brick.
2. `cleanforge.yaml`.
3. `.cleanforge/config.json`.
4. `pubspec.yaml` for the package name.
5. Legacy GetX defaults for state/router/HTTP/serialization/storage/error handling.

The legacy fallback is GetX, GoRouter, Dio, Dart 3 serialization, no storage, Result handling, and a non-lean domain.

## Generated structure

```text
lib/features/<feat>/
  data/
    datasources/local/
    datasources/remote/
    models/
    repositories/
  domain/
    entities/
    repositories/
    usecases/              # omitted with --lean
  presentation/
    cubit/ | bloc/ | riverpod/ | getx/
      pages/
      widgets/
      state or controller/bloc/cubit files
test/features/<feat>/     # paired unit tests (omit with --no-tests)
```

## Scoped wiring

Every generated wiring block uses an exact feature marker:

```dart
// [CLEANFORGE:orders:START]
// routes, imports, DI registrations, or endpoint
// [CLEANFORGE:orders:END]
```

The post-generation hook:

- Adds `static const <camelCase> = '/<snake_case>';` to `app_routes.dart`.
- Adds a GoRoute or AutoRoute entry and matching page import.
- Adds Cubit/Bloc imports and lazy/factory registrations to `service_locator.dart`.
- Adds a GetX binding call for GoRouter/GetX combinations.
- Adds `/api/sample/<feature>/<id>` to `api_endpoints.dart`.
- Runs `dart fix --apply`, `dart format .`, and `build_runner` when required.

## CLI usage

```bash
cleanforge feature orders
cleanforge feature --name orders --lean
cleanforge feature orders --no-tests --skip-existing
cleanforge feature orders --dry-run
```

The CLI validates the feature name as snake_case and refuses to run outside a Dart/Flutter project root. A missing `cleanforge.yaml` produces a legacy GetX warning and continues with defaults.

## Mason usage

```bash
mason make cleanforge_feature --feat orders
```

Standalone usage resolves the project name in this order: supplied project variable, `.cleanforge/config.json`, or `pubspec.yaml`.

## Remove and test cases

```bash
cleanforge remove orders --force
```

Removal deletes the feature folder and test folder, strips matching scoped blocks from `lib/`, formats modified files, and runs `build_runner` for AutoRoute projects.

Relevant tests verify:

- Exact feature block injection and reinjection.
- Multiple wiring slots in one file.
- Prefix-safe stripping, including neighboring names such as `orders_history`.
- Recursive block removal across nested Dart files.
- Create -> feature -> remove rollback.
- Generated Cubit feature files and route/DI/endpoint wiring.
