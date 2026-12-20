# Bricks & Bundling

`cleanforge_cli` ships two Mason bricks compiled directly into Dart bundle files so the standalone CLI and native executables work offline without fetching templates at runtime.

## Brick Locations

| Source Brick | Compiled Bundle | Purpose |
| :--- | :--- | :--- |
| `bricks/cleanforge/` | `lib/src/bundles/cleanforge_bundle.dart` | Starter Clean Architecture project scaffold |
| `bricks/cleanforge_feature/` | `lib/src/bundles/cleanforge_feature_bundle.dart` | Feature slice generator (`data/`, `domain/`, `presentation/`, tests) |

Each brick has:
- `brick.yaml` — variable declarations and defaults.
- `hooks/pre_gen.dart` — prepares/validates variables before rendering.
- `hooks/post_gen.dart` — post-generation cleanup, formatting, and help messages.
- `__brick__/` — Mustache templates rendered by Mason.

## Template Variables (`brick.yaml`)

### `bricks/cleanforge/brick.yaml`
Core variables declared in `brick.yaml`:
- `mode` (`new_project` | `existing_project`)
- `project_name`, `package_name`, `org`, `description`
- `state_management` (`cubit` | `bloc` | `riverpod` | `getx`) and `state`
- `flutter_version`, `dart_sdk_constraint`
- `router` (`go_router` | `auto_route`)
- `http` (`dio` | `http`)
- `serialization` (`dart3` | `freezed` | `json_serializable`)
- `local_storage` (`none` | `shared_preferences` | `hive_ce`)
- `error_handling` (`result` | `fpdart`)
- `lean_domain` (boolean)
- `generate_rules` (boolean)

`CleanforgeConfig.toMasonVars()` (`lib/src/config/cleanforge_config.dart`) also supplies derived boolean flags (`is_getx`, `is_cubit`, `is_bloc`, `is_riverpod`, `is_bloc_family`, `is_go_router`, `is_auto_route`, `is_dio`, `is_http`, `is_dart3_serialization`, `is_freezed`, `is_json_serializable`, `uses_build_runner`, `has_local_storage`, `is_shared_preferences`, `is_hive_ce`, `is_result_error`, `is_fpdart`, `has_domain_usecases`).

### `bricks/cleanforge_feature/brick.yaml`
- `feat` — feature name (used with Mason case helpers such as `{{feat.snakeCase()}}`).

## Avoiding Combinatorial Template Explosion

Instead of duplicating entire directory trees for every combination of state, router, HTTP, serialization, storage, and error handling:
- Keep shared layers (`data/`, `domain/`, `common/`) single-sourced and toggle only small, cohesive blocks with derived booleans (`{{#is_freezed}}...{{/is_freezed}}`, `{{#is_fpdart}}...{{/is_fpdart}}`).
- Isolate stack-specific presentation trees only where the file layout genuinely differs (`presentation_bloc/`, `presentation_cubit/`, `presentation_getx/`, `presentation_riverpod/`).
- Prune unused stack files in `hooks/post_gen.dart` or `FeatureCommand` rather than multiplying template directories.

## Recompiling Bundles

Whenever you edit **any** file inside `bricks/`, run:

```bash
dart run tool/build_bundles.dart
```

The script automatically:
1. Checks that `brick.yaml`, `hooks/pre_gen.dart`, and `hooks/post_gen.dart` exist for both bricks.
2. Runs `dart analyze` on the hook files.
3. Runs `mason bundle <brick> -t dart -o lib/src/bundles`.
4. Formats `lib/src/bundles/`.
5. Runs `dart analyze` on the generated bundle files.

Commit both your changes under `bricks/` **and** the regenerated files in `lib/src/bundles/`.

## Verifying Across Stacks

After bundling, verify that none of the existing GetX, Cubit, BLoC, or Riverpod stacks broke:

```bash
dart test
dart run tool/verify_stacks.dart
```
