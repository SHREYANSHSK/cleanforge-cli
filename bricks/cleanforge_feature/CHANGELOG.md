# Change Log

All notable changes to the "cleanforge_feature" brick will be documented in this file.

## [1.0.0] - 2026-12-18

### Added
- Soft-freeze migration notice in `post_gen.dart` (shown when invoked outside `cleanforge_cli`) and `README.md`.
- Paired unit test templates under `test/features/<feat>/`.
- Structured `// TODO(ai):` logic anchors in Entity, Model, Remote/Local DataSource, and Page templates.

### Fixed
- Rethrew `NoInternetException` and removed `package:dio/dio.dart` dependency from feature remote datasource templates.
- Synced feature repository template with `implements`, `NoInternetException` -> `NetworkFailure`, `e.isUnauthorized` -> `UnauthorizedFailure`, and removed hardcoded `'{{feat}}_id'` cache key.
- Removed `showToastNotification` UI side effects and fixed `Log.error` argument order in Cubit, Bloc, and GetX controller templates; added `isClosed` guard in Cubit.

### Changed
- Updated `help_message.dart` next steps to include `cleanforge method --endpoint`, `APIEndpoints`/`AppRoutes` guidance, and `// TODO(ai):` anchor guidance.

## [1.0.1+2] - 2026-12-12

### Added
- Feature presentation variants for Cubit, Bloc, Riverpod, and GetX.
- Automatic route and page wiring for GoRouter and AutoRoute.
- Cubit and Bloc service-locator imports and registrations.
- GetX binding wiring for GoRouter/GetX projects.
- Lean-domain feature generation that removes UseCase files and updates constructors or registrations.
- Configuration resolution from `cleanforge.yaml`, `.cleanforge/config.json`, and `pubspec.yaml`.
- Feature-scoped markers for imports, routes, DI registrations, and API endpoints.
- Conditional `build_runner`, `dart fix --apply`, and `dart format .` post-generation steps.

### Changed
- Replaced the fixed GetX-only feature template with state-aware presentation folders.
- Updated pre-generation hooks to derive and normalize state, router, HTTP, serialization, storage, and lean-domain variables.
- Improved route and API endpoint wiring for existing project architectures.
- Updated the brick README with configuration resolution, generated structure, scoped wiring, CLI/Mason usage, and test coverage.

### Fixed
- Replaced feature wiring in matching scoped marker blocks instead of duplicating imports or routes.
- Preserved neighboring feature blocks when feature names share prefixes.
- Determined package and project names reliably through CleanForge configuration and `pubspec.yaml`.
- Added exact snake_case feature validation before generation.

### Test Coverage
- Idempotent block injection and reinjection.
- Multiple scoped wiring slots in the same file.
- Prefix-safe feature block removal.
- Nested-directory scoped wiring cleanup.
- Feature file generation and route/DI/endpoint parity.
- Create -> feature -> remove lifecycle rollback.

## [1.0.0] - 2025-10-20

### Added
- Initial release of cleanforge_feature brick
- Complete feature module generation
- Data layer templates (models, datasources, repositories)
- Domain layer templates (entities, repositories, usecases)
- Presentation layer templates (controllers, views, bindings)
- Automatic route integration
- State management setup

### Features
- Feature scaffolding with Clean Architecture
- Automatic route registration
- GetX controller and binding setup
- Repository pattern implementation
- Use case template generation
- Data source integration

### Templates
- Data Layer
  - Local/Remote datasources
  - Models and request models
  - Repository implementation
- Domain Layer
  - Entities
  - Repository interfaces
  - Use cases
- Presentation Layer
  - Controller
  - View
  - Binding
  - State management
  - Feature-specific widgets

## [1.0.1] - 2025-10-20

### Fixed
- Template variable resolution
- File naming consistency
- Missing imports in generated files

### Changed
- Improved template structure
- Enhanced code documentation
- Updated generation hooks