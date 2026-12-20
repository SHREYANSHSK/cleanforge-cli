# Changelog

All notable changes to the CleanForge CLI project are documented in this file.

## [1.0.0] - 2026-12-18

### Added
- Value equality (`==`, `hashCode`, `toString`) on `Failure`, `Success`, `Err`, and `HomeEntity` (`const` constructor + `copyWith`).
- `NetworkFailure` and `UnauthorizedFailure` domain failure classes (plus optional `statusCode` on `Failure`).
- `if (isClosed) return;` guard after `await` in `HomeCubit` and feature `Cubit` templates.
- `--endpoint` (`-e`) flag on `cleanforge method` supporting static paths and path variables (e.g., `/items/{id}`), automatically wiring declarations into `APIEndpoints` inside scoped `// [CLEANFORGE:<feature>:START/END]` blocks and passing path/query/body arguments in the remote datasource.
- `endpoint` parameter support on the MCP `add_method` tool.
- `NoInternetException` in `lib/common/core/utils/errors/exceptions.dart` for offline network failures without UI coupling.
- Material 3 light and dark `ColorScheme` definitions in `AppTheme`.
- Expanded `AiRulesGenerator` with concrete `WRONG` / `RIGHT` examples for `APIEndpoints`, `AppRoutes`, typography, colors, gradients, spacing, gaps, strings, icons, images, validators, logging, storage, and widget decomposition, plus documentation-maintenance rules.

### Changed
- Refactored `AppSizes`, `AppGaps`, and `AppTextStyles` to semantic Material 3 / 4pt–8pt design tokens powered by `GoogleFonts.inter` / `GoogleFonts.jetBrainsMono` and removed `flutter_screenutil` (`ScreenUtilInit`).
- Standardized `AppColors` to ARGB hex literals (`Color(0xAARRGGBB)`) and semantic camelCase names (`surfaceDark`, `surfaceElevated`, `borderDark`, `overlayDark`, `mutedLight`, `purpleBg`, `redBg`, `yellowBg`, `greenBg`, `blueBg`, etc.) and updated all widget theme references.
- Removed UI toast calls from `DioClient` and `HttpClient`; both now throw `NoInternetException` when offline, and `DioClient.upload` validates `FormData`.
- Guarded `Log` output and `DioClient.logResponse` body pretty-printing with `kDebugMode`.
- Updated `SecureStorageClient` to reuse `LocalKeys.accessToken` when local storage is enabled.
- Updated `README.md` and brick help messages (`bricks/cleanforge/hooks/src/help_message.dart`, `bricks/cleanforge_feature/hooks/src/help_message.dart`) for `--endpoint`, `APIEndpoints`, `AppRoutes`, and updated design tokens.

### Fixed
- Fixed `NoInternetException` being swallowed by `HomeRemoteDataSourceImpl`, feature remote datasources, and `MethodSliceGenerator`; removed leaky `package:dio/dio.dart` imports by normalizing `DioException` inside `DioClient`.
- Fixed `AppBinding.dependencies()` to be synchronous (`void`) and moved `ThemeController.loadThemeFromStorage()` into `main.dart` so persisted theme mode loads across all state stacks (including Riverpod).
- Fixed `FocusNode` leak in `Helpers.dismissKeyboard()`, changed `Helpers.copyToClipboard()` to return `Future<void>`, and improved `Helpers.getTimeDifference()` for future/sub-second dates.
- Fixed `Validators.validatePassword()` missing uppercase check, fixed `validateGithub()` regex, allowed Unicode/hyphens/apostrophes in `validateName()`, and precompiled `RegExp` fields.
- Fixed `AppNavigatorObserver` to track `Route<dynamic>` instances accurately, expose an unmodifiable `navigationPath`, and log transitions via `Log.debug`.
- Removed `showToastNotification(...)` UI side effects and fixed `Log.error` argument order in `HomeCubit`, `HomeBloc`, `HomeController`, and `cleanforge_feature` presentation templates.
- Made `showToastNotification()` theme-aware using active `ThemeData` `colorScheme` and `textTheme` instead of hardcoded `AppColors.white`.
- Updated `HomeModel` (`dart3` and `json_serializable`) to use composition instead of `extends HomeEntity`, switched `HomeRepositoryImpl` and feature repositories to `implements`, removed hardcoded `'{{feat}}_id'` cache key from feature repositories, and renamed `UseCase` generic parameter `Type` to `T`.
- Fixed `AppTheme.darkTheme` using `RAppBarTheme.lightAppBarTheme` instead of `RAppBarTheme.darkAppBarTheme`.
- Fixed `AppGradients.blackGradient` having only 1 color stop (violating Flutter's `LinearGradient` assertion).
- Fixed circular import between `DioInterceptor` and `DioClient`.
- Removed fire-and-forget async storage-clearing side effect from the `APIException` constructor; added `isUnauthorized` getter handled cleanly in `HomeRepositoryImpl`.
- Fixed `HomeRepositoryImpl` storing `model.id` as an access token (now calls `localDataSource.setUserId(model.id)`).
- Fixed `AppRouter` (GoRouter) setting route `name` equal to URL `path` (`AppRoutes.home`); now uses `name: 'home'`.
- Fixed `outlined_button_theme.dart` border radius token (`AppSizes.f16` -> `AppSizes.radiusMd`).
- Fixed MCP `_generateFeature` referencing `rest_client/api_endpoints.dart` instead of `api_endpoints.dart`.

## [1.0.0] - 2026-12-15

### Added
- Native stdio JSON-RPC 2.0 MCP server (`cleanforge mcp`, protocol `2024-11-05`) exposing `inspect_architecture`, `create_project`, `generate_feature`, `add_method`, and `remove_feature`.
- Self-update command (`cleanforge update`) powered by `pub_updater` with graceful offline error handling.
- `cleanforge method <feature_name> <method_name>` command for `package:analyzer` AST-based vertical-slice method evolution across Data, Domain, Presentation, DI, and Tests (`--return`, `--params`, `--http`, `--dry-run`, `--interactive`).
- `cleanforge feature` flags: `--tests` / `--no-tests` (default `true`), `--skip-existing`, and `--dry-run`.
- Paired unit test generation for `home` and added features.
- `AiRulesGenerator` to render stack-aware `CLAUDE.md`, `GEMINI.md`, `.cursor/rules/cleanforge.mdc`, and `.agents/skills/cleanforge/SKILL.md`.
- `cleanforge sync-rules [--force]` command to generate or refresh AI agent rule files from `cleanforge.yaml`.
- `--ai-rules` / `--no-ai-rules` flag on `cleanforge create` (default `true`).
- Structured `// TODO(ai):` logic anchors in `bricks/cleanforge_feature` templates and `MethodSliceGenerator`.
- Soft-freeze migration banner and CLI tip in `bricks/cleanforge` and `bricks/cleanforge_feature` when invoked outside `cleanforge_cli`.
- GitHub Actions CI (`.github/workflows/ci.yml`) and cross-platform native binary release workflow (`.github/workflows/release.yml`) for Linux, macOS (arm64 & x64), and Windows.
- MIT `LICENSE`, `CONTRIBUTING.md`, and complete MCP/CLI documentation in `README.md`.

### Changed
- Stored access tokens with `flutter_secure_storage` in `SecureStorageClient`.
- Suppressed `stdout` logging and update-check banners when running `cleanforge mcp` to keep the JSON-RPC stdio transport clean.

## [0.1.0] - 2026-12-12

### Added
- Standalone `cleanforge` Dart CLI with create, feature, remove, version, verbose, and completion support.
- Mason bundle wrappers for the `cleanforge` and `cleanforge_feature` bricks.
- Interactive project setup wizard for Flutter SDK, state, routing, HTTP, serialization, storage, error handling, and lean-domain choices.
- Architecture presets (`production`, `riverpod`, `rapid`), Flutter SDK pinning via `.fvmrc`, `cleanforge.yaml` persistence, scoped DI/route wiring, and exact `cleanforge remove` rollback.
