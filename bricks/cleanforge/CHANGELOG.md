# Change Log

All notable changes to the "cleanforge" brick will be documented in this file.

## [1.0.0] - 2026-12-18

### Added
- Soft-freeze migration notice in `post_gen.dart` (shown when invoked outside `cleanforge_cli`) and `README.md`.
- Paired unit tests for the starter `home` feature under `test/features/home/`.
- Material 3 light and dark `ColorScheme` definitions in `AppTheme`.
- `NoInternetException` in `lib/common/core/utils/errors/exceptions.dart`.

### Changed
- Refactored `AppSizes`, `AppGaps`, and `AppTextStyles` to semantic Material 3 / 4pt–8pt tokens and removed `flutter_screenutil` (`ScreenUtilInit`).
- Standardized `AppColors` to ARGB hex literals and semantic camelCase names (`surfaceDark`, `surfaceElevated`, `borderDark`, `overlayDark`, `mutedLight`, `purpleBg`, `redBg`, `yellowBg`, `greenBg`, `blueBg`, etc.) and updated all widget theme references.
- Stored access tokens with `flutter_secure_storage` in `SecureStorageClient` (reusing `LocalKeys.accessToken` when local storage is enabled).
- Removed UI toast calls from `DioClient` and `HttpClient`; both throw `NoInternetException` when offline, and `DioClient.upload` validates `FormData`.
- Guarded `Log` output and `DioClient.logResponse` body pretty-printing with `kDebugMode`.
- Updated `help_message.dart` next steps to include `cleanforge method --endpoint`, `APIEndpoints`/`AppRoutes` guidance, and `cleanforge sync-rules`.

### Fixed
- Fixed `NoInternetException` rethrow and removed `package:dio/dio.dart` leak in `HomeRemoteDataSourceImpl` (normalized inside `DioClient`).
- Fixed `AppBinding.dependencies()` to synchronous `void` and moved `ThemeController.loadThemeFromStorage()` to `main.dart` for all state stacks.
- Fixed `Helpers.dismissKeyboard()` `FocusNode` leak, `copyToClipboard()` return type/casing, and `getTimeDifference()` edge cases.
- Fixed `Validators` (precompiled `RegExp`s, uppercase password check, GitHub regex, Unicode names).
- Fixed `AppNavigatorObserver` route tracking by `Route<dynamic>` instance and switched logs to `Log.debug`.
- Removed `showToastNotification` calls and fixed `Log.error` arg order in `HomeCubit`, `HomeBloc`, and `HomeController`; added `isClosed` guard in `HomeCubit`.
- Made `showToastNotification()` theme-aware for dark mode.
- Added value equality to `Failure`, `Success`, `Err`, and `HomeEntity`; added `NetworkFailure`/`UnauthorizedFailure`; switched `HomeModel` to composition, `HomeRepositoryImpl` to `implements`, and `UseCase` generic `Type` -> `T`.
- Fixed `AppTheme.darkTheme` using `RAppBarTheme.lightAppBarTheme` instead of `RAppBarTheme.darkAppBarTheme`.
- Fixed `AppGradients.blackGradient` having only 1 color stop.
- Fixed circular import between `DioInterceptor` and `DioClient`.
- Removed async storage-clearing side effect from the `APIException` constructor; added `isUnauthorized` getter handled in `HomeRepositoryImpl`.
- Fixed `HomeRepositoryImpl` calling `setAccessToken(model.id)` instead of `setUserId(model.id)`.
- Fixed `AppRouter` (GoRouter) duplicating `AppRoutes.home` as the route `name` (now uses `name: 'home'`).
- Fixed `outlined_button_theme.dart` using `AppSizes.f16` for border radius.

## [2.0.0] - 2026-12-12

### Added
- Multiple state-management presentation variants: Cubit, Bloc, Riverpod, and GetX.
- GoRouter and AutoRoute project templates.
- Dio and HTTP REST client options.
- Dart 3, Freezed, and `json_serializable` serialization options.
- Shared Preferences and Hive CE storage clients.
- Result and `fpdart` error-handling options.
- Lean domain mode that removes UseCase classes and updates template wiring.
- `cleanforge.yaml` project configuration persistence.
- `.cleanforge/config.json` compatibility metadata.
- Flutter SDK pinning with `.fvmrc` and Dart SDK constraint mapping.
- Preset-compatible Mason variables and derived template booleans.
- Project and existing-project generation modes.
- AI rules generation control through `generate_rules`.
- Post-generation cleanup for unused state, router, HTTP, storage, and DI files.
- Automatic `flutter pub get`, conditional `build_runner`, `dart fix --apply`, and formatting.

### Changed
- Replaced the original GetX-only project structure with architecture-selectable templates.
- Expanded `brick.yaml` variables for state, router, HTTP, serialization, storage, error handling, SDK, and lean domain settings.
- Updated pre-generation and post-generation hooks to derive configuration consistently.
- Updated the brick README with presets, variables, SDK mappings, Mason usage, and development steps.

### Fixed
- Added Flutter and Dart SDK constraint mappings for pinned and system SDK modes.
- Improved cleanup and variable handling across independent architecture choices.

### Test Coverage
- Preset construction and configuration round trips.
- Invalid YAML enum validation.
- Mason variable and derived boolean generation.
- Flutter-to-Dart SDK constraint mapping.
- Interactive and lifecycle scaffolding behavior.

## [1.0.0] - 2025-10-20

### Added
- Initial release of cleanforge brick
- Complete project structure generation with Clean Architecture
- GetX integration with state management setup
- Theme management system with light/dark mode support
- Built-in error handling and logging system
- Network layer with REST client configuration
- Local storage integration
- Base widgets and utilities
- Environment configuration
- Route management system

### Features
- Automatic project scaffolding
- Core utilities and helpers
- Theme system with customizable components
- Network layer with interceptors
- Local storage management
- Error handling and logging
- Navigation system

### Dependencies
- GetX for state management
- Dio for network requests
- Hive for local storage
- Logger for debugging

## [1.0.1] - 2025-10-20

### Fixed
- Path resolution issues on Windows
- Template variable interpolation
- Missing pubspec dependencies

### Changed
- Improved error messages
- Updated documentation
- Enhanced code generation templates
