# cleanforge_feature Brick

Mason brick for scaffolding a Clean Architecture feature module (`data/`, `domain/`, `presentation/`) with reversible, feature-scoped auto-wiring.

## Features

- Generates `data/` (datasources, models, repository impl), `domain/` (entities, repository interface, usecases), and `presentation/` (bindings, controllers, pages, states, widgets) under `lib/features/<feat>/`.
- Resolves `project_name` and `state_management` from `vars`, `.cleanforge/config.json`, or `pubspec.yaml`.
- Idempotently auto-wires routes, imports, bindings, and API endpoints wrapped in scoped markers for safe rollback via `cleanforge remove <feature_name>`:
  - `lib/routes/app_routes.dart`
  - `lib/routes/app_pages.dart`
  - `lib/common/resources/network_resources/api_endpoints.dart`

```dart
// [CLEANFORGE:<feature_name>:START]
...
// [CLEANFORGE:<feature_name>:END]
```

## Variables

| Variable | Description | Default |
| :--- | :--- | :--- |
| `feat` | Feature name in `snake_case` (e.g. `orders`) | `new_feature` |

## Usage

Recommended via `cleanforge_cli` (reads `cleanforge.yaml` automatically):

```bash
cleanforge feature orders
```

Or standalone via Mason:

```bash
mason make cleanforge_feature --feat orders
```
