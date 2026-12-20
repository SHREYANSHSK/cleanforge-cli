import 'dart:io';

import 'package:path/path.dart' as p;

import '../config/cleanforge_config.dart';

/// Generates stack-aware AI coding agent rule and skill files into a
/// CleanForge Flutter project root.
class AiRulesGenerator {
  /// Creates an [AiRulesGenerator].
  const AiRulesGenerator();

  /// Relative paths of the 4 generated AI agent rule files.
  static const List<String> ruleFileRelativePaths = <String>[
    'CLAUDE.md',
    'GEMINI.md',
    '.cursor/rules/cleanforge.mdc',
    '.agents/skills/cleanforge/SKILL.md',
  ];

  /// Writes `CLAUDE.md`, `GEMINI.md`, `.cursor/rules/cleanforge.mdc`, and
  /// `.agents/skills/cleanforge/SKILL.md` into [targetDir] using [config].
  ///
  /// Returns the relative paths of all written files.
  Future<List<String>> generate(
    Directory targetDir,
    CleanforgeConfig config,
  ) async {
    final files = <String, String>{
      'CLAUDE.md': renderClaudeMd(config),
      'GEMINI.md': renderGeminiMd(config),
      '.cursor/rules/cleanforge.mdc': renderCursorRule(config),
      '.agents/skills/cleanforge/SKILL.md': renderAgentSkill(config),
    };

    final written = <String>[];
    for (final entry in files.entries) {
      final file = File(p.join(targetDir.path, entry.key));
      if (!file.parent.existsSync()) {
        await file.parent.create(recursive: true);
      }
      await file.writeAsString(entry.value);
      written.add(entry.key);
    }
    return written;
  }

  /// Renders `CLAUDE.md` for Claude Code.
  String renderClaudeMd(CleanforgeConfig config) {
    return '''
# CLAUDE.md — CleanForge Project Guardrails

${_renderCoreBody(config)}''';
  }

  /// Renders `GEMINI.md` for Gemini CLI and Antigravity.
  String renderGeminiMd(CleanforgeConfig config) {
    return '''
# GEMINI.md — CleanForge Project Guardrails

${_renderCoreBody(config)}''';
  }

  /// Renders `.cursor/rules/cleanforge.mdc` with Cursor YAML frontmatter.
  String renderCursorRule(CleanforgeConfig config) {
    return '''
---
description: CleanForge Clean Architecture guardrails, active stack conventions, and AI workflow rules.
globs: ["lib/**/*.dart", "test/**/*.dart"]
alwaysApply: true
---

# CleanForge Architecture Rules

${_renderCoreBody(config)}''';
  }

  /// Renders `.agents/skills/cleanforge/SKILL.md` with Agent Skill frontmatter.
  String renderAgentSkill(CleanforgeConfig config) {
    return '''
---
name: cleanforge
description: Scaffold and evolve Clean Architecture features, endpoints, and tests using the CleanForge CLI.
---

# CleanForge Agent Skill

${_renderCoreBody(config)}''';
  }

  String _renderCoreBody(CleanforgeConfig config) {
    final errorHandlingDescription = config.errorHandling == 'result'
        ? '`result` (Dart 3 sealed `Result<T>`: `Success<T>` / `Err<T>`)'
        : '`fpdart` (`Either<Failure, T>`: `Right` / `Left`)';

    final domainLayerMode = config.leanDomain
        ? 'Lean 2-layer without UseCases (`lean_domain: true`)'
        : 'Strict 3-layer with UseCases (`lean_domain: false`)';

    final errorConvention = config.errorHandling == 'result'
        ? '- **Error Handling (`result`):** Handle repository responses with exhaustive Dart 3 `switch (result) { case Success(:final data): ... case Err(:final failure): ... }` (or `result.fold(...)`).'
        : '- **Error Handling (`fpdart`):** Handle repository responses with `result.fold((failure) => ..., (data) => ...)`.';

    final buildRunnerConvention = config.needsBuildRunner
        ? '\n- **Code Generation (`build_runner`):** Run `dart run build_runner build --delete-conflicting-outputs` after editing `@riverpod`, `@freezed`, `@JsonSerializable`, or `@RoutePage` annotations.'
        : '';

    final presentationDir = switch (config.state) {
      'bloc' => 'bloc/',
      'riverpod' => 'providers/',
      'getx' => 'bindings/\n          controllers/\n          states/',
      _ => 'cubit/',
    };
    final useCaseStructure = config.leanDomain
        ? ''
        : '''
      domain/
        entities/
        repositories/
        usecases/
''';
    final useCaseNote = config.leanDomain
        ? '- Lean domain mode is active: do not create or reference `domain/usecases/`; repositories are injected directly into presentation classes.'
        : '- Strict domain mode is active: data repository implementations depend on data sources, presentation depends on UseCases, and UseCases depend on repository interfaces.';

    final storageTree = config.localStorage == 'none'
        ? ''
        : '''
      storage_resources/
        local_client.dart             # LocalClient (${config.localStorage})
        local_keys.dart               # LocalKeys cache key constants
''';

    final resultTree = config.errorHandling == 'result'
        ? '''
          result.dart                 # Sealed Result<T> (Success / Err)
'''
        : '';

    final routerExamples = config.router == 'auto_route'
        ? '''     - WRONG: `context.router.pushNamed('/products')`
     - RIGHT: `context.router.pushNamed(AppRoutes.products)` (or `context.router.push(const ProductsRoute())`)'''
        : '''     - WRONG: `context.go('/products')`, `context.push('/products/details')`, `context.replace('/login')`
     - RIGHT: `context.go(AppRoutes.products)`, `context.push(AppRoutes.products)`, `context.replace(AppRoutes.login)`''';

    final useCasesUtilTree = config.leanDomain
        ? ''
        : '''
        use_cases/
          use_cases.dart              # Base UseCaseWithParams<T, Params> / UseCaseWithoutParams<T> contract
''';

    return '''
## 1. Active Architecture Stack
Configured in `cleanforge.yaml`:
- **Organization:** `${config.org}`
- **State Management:** `${config.state}`
- **Routing:** `${config.router}`
- **HTTP Client:** `${config.http}`
- **Serialization:** `${config.serialization}`
- **Local Storage:** `${config.localStorage}`
- **Secure Storage:** `flutter_secure_storage` (`lib/common/resources/secure_storage_resources/`)
- **Error Handling:** $errorHandlingDescription
- **Domain Layer Mode:** $domainLayerMode

Treat `cleanforge.yaml` as the source of truth for every choice above. Do not silently replace one stack with another.

## 2. Required Project Structure
Use and preserve this structure. Place every generated module under the exact paths shown.

```text
lib/
  app/
    app.dart                          # Root MaterialApp / MaterialApp.router
    di/
      app_binding.dart                # GetX Bindings (when state == getx)
      core_providers.dart             # Riverpod core providers (when state == riverpod)
      service_locator.dart            # GetIt sl registrations (when state == cubit | bloc)
    page_not_found.dart               # Fallback 404 route screen
  common/
    core/
      theme/
        theme.dart                    # AppTheme (Material 3 ColorScheme lightTheme / darkTheme)
        theme_controller.dart         # ThemeController (persistence & switching)
        widget_themes/                # Material widget themes (appbar, button, card, text, input, etc.)
      utils/
        errors/
          exceptions.dart             # Typed data-layer Exceptions (APIException, NoInternetException, StorageException)
          failures.dart               # Domain-layer Failures with ==/hashCode (Server, Network, Unauthorized, Cache)
$resultTree        helpers/
          helpers.dart                # Shared pure utility & formatting helpers
        logger/
          app_logger.dart             # Centralized kDebugMode-guarded Log utility
        navigator_observer/
          app_navigator_observer.dart # Route lifecycle observer
        type_def/
          type_def.dart               # Shared ResultFuture / ResultVoid typedefs
$useCasesUtilTree        validators/
          app_validators.dart         # Validators (requiredField, validateEmail, validateName, etc.)
    resources/
      app_resources.dart              # Barrel export for app_resources/*
      app_resources/
        app_colors.dart               # AppColors semantic ARGB hex palette tokens
        app_gaps.dart                 # AppGaps (const SizedBox gaps aligned with AppSizes)
        app_gradients.dart            # AppGradients reusable 2+-stop gradients
        app_sizes.dart                # AppSizes (const 4pt/8pt spacing, radii, icons, breakpoints)
        app_strings.dart              # AppStrings reusable static strings (labels, hints, errors, messages)
        app_text_styles.dart          # AppTextStyles (semantic Material 3 TextTheme + mono roles)
      multimedia_resources/
        app_icons.dart                # AppIcons icon constants
        app_images.dart               # AppImages asset path constants
      network_resources/
        api_endpoints.dart            # APIEndpoints (scoped per feature)
        network_info/
          network_info.dart           # Connectivity checker
        rest_client/
          rest_client.dart            # Abstract RestClient interface
          clients/                    # DioClient or HttpClient implementation
      secure_storage_resources/
        secure_storage_client.dart    # SecureStorageClient (tokens & secrets)
$storageTree    widgets/                          # App-wide reusable UI widgets (theme_switch_icon, toast_message, etc.)
  features/
    <feature_name>/
      data/
        datasources/
          local/                      # LocalDataSource using LocalClient & LocalKeys
          remote/                     # RemoteDataSource using RestClient & APIEndpoints
        models/                       # DTO Models with fromJson / toJson / toEntity()
        repositories/                 # RepositoryImpl mapping Exceptions -> Failures
$useCaseStructure      presentation/
        $presentationDir
        pages/                        # Thin declarative *_page.dart scaffolds
        widgets/                      # Feature-specific extracted widgets
  routes/
    app_routes.dart                   # AppRoutes route path constants
    app_router.dart                   # AppRouter (GoRouter or AutoRoute)
  main.dart
test/
  features/
    <feature_name>/
  widget_test.dart
docs/                                 # Optional ADRs, API notes, and setup guides
CHANGELOG.md                          # Keep a Changelog history ([Unreleased] section)
README.md                             # Project overview, setup, and active architecture docs
cleanforge.yaml
.fvmrc
```

$useCaseNote
- Generated presentation code uses `presentation/$presentationDir` (relative to `lib/features/<feature>/`).
- Keep feature boundaries explicit; one feature must not import another feature's private implementation classes. Share only `lib/app/`, `lib/common/`, `lib/routes/`, or public domain contracts.
- Put reusable app-wide code in `lib/app/`, `lib/common/`, or `lib/routes/`; keep feature-only code under `lib/features/<feature>/`.

## 3. Mandatory CLI Guardrails
- **NEVER** manually create a feature folder or feature boilerplate under `lib/features/`. Run `cleanforge feature <snake_case_name>` first.
- **NEVER** manually add an endpoint or method across Data, Domain, Presentation, DI, and Tests. Run `cleanforge method <feature_name> <methodName> --return "<Type>" --params "<Type name>" --endpoint "<path>"` first (supports `{var}`, `:var`, and `\$var` path variables).
- **NEVER** manually edit shared registry files outside feature markers:
  - `lib/app/di/service_locator.dart`
  - `lib/routes/app_router.dart`
  - `lib/routes/app_routes.dart`
  - `lib/common/resources/network_resources/api_endpoints.dart` (when modifying or updating an existing feature's endpoint path, edit **only** inside its `// [CLEANFORGE:<feature>:START]` ... `// [CLEANFORGE:<feature>:END]` block and keep the markers intact)
- Only feature-scoped generated blocks may be edited by automation:
  - `// [CLEANFORGE:<feature>:START]`
  - `// [CLEANFORGE:<feature>:END]`
- **ALWAYS** use `cleanforge remove <feature_name>` to delete a feature (including the starter `home` feature). Never delete the directory and leave route, DI, or endpoint registrations behind.
- Before changing architecture-wide configuration, edit `cleanforge.yaml` deliberately and run `cleanforge sync-rules --force`.
- Use flutter secure storage for sensitive tokens and credentials; never store them in shared preferences or local storage.
- Use `lib/common/widgets/toast_message.dart` for user-facing error/warning/success messages instead of displaying them directly in the UI.
- Keep generated and handwritten code separate where the project already marks generation boundaries.

## 4. Strict Clean Architecture & UI Resource Guardrails
1. **Explore & Utilize Existing Project Folders First:**
   - Before writing any UI, helper, network, storage, or data code, inspect `lib/app/`, `lib/common/core/`, `lib/common/resources/`, `lib/common/widgets/`, and `lib/routes/`.
   - **NEVER** duplicate existing utilities, themes, resources, or widgets. Reuse and extend the existing centralized files.
2. **Typography, Colors, Gradients & Theming (`AppTextStyles`, `AppColors`, `AppGradients`, `lib/common/core/theme/`):**
   - **NEVER** hardcode `TextStyle(...)`, `GoogleFonts.*(...)`, `Color(0xFF...)`, `Colors.*`, `LinearGradient(...)`, or inline `ThemeData` overrides inside feature pages or widgets:
     - WRONG: `Text('Title', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: Color(0xFF1A1A1A)))`
     - RIGHT: `Text(AppStrings.title, style: Theme.of(context).textTheme.titleMedium?.copyWith(color: AppColors.cardBackground))` (or `AppTextStyles.monoBody` for code/tabular text)
     - WRONG: `Container(decoration: BoxDecoration(color: Colors.black, gradient: LinearGradient(colors: [Colors.cyan, Colors.purple])))`
     - RIGHT: `Container(decoration: const BoxDecoration(color: AppColors.black, gradient: AppGradients.cyanPurpleGradient))`
     - WRONG: `AppColors.black2`, `AppColors.white2`, `AppColors.purplebg`, `Color.fromRGBO(17, 17, 17, 1)`, or `LinearGradient(colors: [AppColors.black])`
     - RIGHT: `AppColors.surfaceDark`, `AppColors.mutedLight`, `AppColors.purpleBg`, `Color(0xFF111111)`, and `AppGradients.blackGradient` (always ≥ 2 color stops)
     - WRONG: Reading deprecated `Theme.of(context).primaryColor` or `secondaryHeaderColor`, or reusing `lightAppBarTheme` inside `darkTheme`
     - RIGHT: `Theme.of(context).colorScheme.primary` / `.surface` and matching `darkAppBarTheme` in `AppTheme.darkTheme`
   - **ALWAYS** use `AppTextStyles` (`lib/common/resources/app_resources/app_text_styles.dart`), `AppColors` (`app_colors.dart`), `AppGradients` (`app_gradients.dart`), and `AppTheme` / `ThemeController` (`lib/common/core/theme/theme.dart`, `theme_controller.dart`, `widget_themes/*`).
   - If a new widget theme, color, gradient, or typography token is needed, add it to `lib/common/core/theme/widget_themes/`, `app_colors.dart`, `app_gradients.dart`, or `app_text_styles.dart` first and reference it.
3. **Design Tokens & App Resources (`lib/common/resources/`):**
   - **NEVER** hardcode magic numbers for spacing, padding, sizes, gaps, static UI strings, icons, or asset image paths directly in UI pages or widgets:
     - WRONG: `SizedBox(height: 16)`, `SizedBox(width: 12)`, `EdgeInsets.symmetric(horizontal: 16, vertical: 12)`
     - RIGHT: `AppGaps.h16`, `AppGaps.w12`, `EdgeInsets.symmetric(horizontal: AppSizes.lg, vertical: AppSizes.md)`
     - WRONG: `Text('Page Not Found')`, `Icon(Icons.home)`, `Image.asset('assets/images/sampleImages.png')`
     - RIGHT: `Text(AppStrings.pageNotFound)`, `Icon(AppIcons.home)`, `Image.asset(AppImages.homeBackground)`
   - **ALWAYS** use or add constants inside `lib/common/resources/app_resources/` (`AppSizes`, `AppGaps`, `AppColors`, `AppStrings`, `AppGradients`, `AppTextStyles`, or barrel `lib/common/resources/app_resources.dart`) and `lib/common/resources/multimedia_resources/` (`AppIcons`, `AppImages`).
4. **Centralized Navigation (`AppRouter` & `AppRoutes`):**
   - **NEVER** call `Navigator.push(...)` or pass raw route string literals (`'/home'`, `'/products'`, `'/login'`) to ANY navigation method (`context.go`, `context.push`, `context.goNamed`, `context.pushNamed`, `context.replace`, `context.router.pushNamed`, `Get.toNamed`, etc.).
   - **ALWAYS** import `lib/routes/app_routes.dart` and pass `AppRoutes.<routeName>` constants:
$routerExamples
   - **ALWAYS** configure routes in `AppRouter` (`lib/routes/app_router.dart`) referencing `AppRoutes.<routeName>` constants (never string literals) and keep GoRouter `name` distinct from `path` (e.g., `path: AppRoutes.home, name: 'home'`). If a new route constant is needed, add it inside the feature's `// [CLEANFORGE:<feature>:START/END]` block in `lib/routes/app_routes.dart` first and wire it in `app_router.dart` using `AppRoutes.<name>`.
5. **Validators, Logging, Errors, Formatters & Helpers (`lib/common/core/utils/`):**
   - **NEVER** write inline validation logic, regexes, `print(...)` calls, ad-hoc formatters, or helper functions inside `*_page.dart` or state controllers/cubits/blocs/providers:
     - WRONG: `validator: (v) => v == null || !v.contains('@') ? 'Invalid email' : null`
     - RIGHT: `validator: Validators.validateEmail` (or `validator: (v) => Validators.requiredField(v, fieldName: 'Order ID')`)
     - WRONG: `print('Error loading orders: \$e')`, `debugPrint(e.toString())`
     - RIGHT: `Log.error('Error loading orders', e, stackTrace)` (never pass a `List` as the error argument, e.g. `Log.error(failure, ['...'])`)
   - Place and reuse all form validators in `lib/common/core/utils/validators/app_validators.dart` (`Validators`: `requiredField`, `validateEmail`, `validateName`, `validatePassword`, `validateLoginPassword`, etc.).
   - Define custom exceptions in `lib/common/core/utils/errors/exceptions.dart` (`APIException`, `NoInternetException`, `StorageException`) and domain failures in `lib/common/core/utils/errors/failures.dart`. Keep exception constructors pure (no async I/O or storage-clearing side effects); check `e.isUnauthorized` and handle `NoInternetException` inside repositories.
   - Place shared helpers (`Helpers.dismissKeyboard()` via `FocusManager.instance.primaryFocus?.unfocus()`, `Future<void> Helpers.copyToClipboard()`), `kDebugMode`-guarded logging (`Log` with `DevelopmentFilter`), and typedefs in `lib/common/core/utils/helpers/helpers.dart`, `lib/common/core/utils/logger/app_logger.dart`, and `lib/common/core/utils/type_def/type_def.dart`.
   - Use `AppNavigatorObserver`'s unmodifiable `navigationPath` (tracked by `Route<dynamic>` instance identity).
6. **Strict Two-Tier Widget Decomposition (`presentation/widgets/` vs `lib/common/widgets/`):**
   - Keep `lib/features/<feature>/presentation/pages/<feature>_page.dart` thin and declarative—only page scaffolding, state listener/builder wiring, and high-level layout composition.
   - WRONG: Building a 150-line order card or custom toast/button inline inside `orders_page.dart`, or importing `features/orders/presentation/widgets/order_button.dart` inside `features/profile/`.
   - RIGHT: Put single-feature cards/forms in `lib/features/orders/presentation/widgets/order_card.dart`, and shared buttons/toasts/overlays/empty states in `lib/common/widgets/`.
7. **Local Storage, Secure Storage & Cache Keys (`lib/common/resources/storage_resources/`):**
   - **NEVER** hardcode raw string storage keys or store sensitive tokens in plain local storage:
     - WRONG: `localClient.getData('userId')`, `prefs.setString('accessToken', token)`
     - RIGHT: `localClient.getData(LocalKeys.userId)`, `secureStorageClient.write(key: LocalKeys.accessToken, value: token)`
   - **ALWAYS** check `lib/common/resources/storage_resources/local_keys.dart` (`LocalKeys`) and `local_client.dart` (`LocalClient`) first (and `lib/common/resources/secure_storage_resources/secure_storage_client.dart` for sensitive tokens/credentials, reusing `LocalKeys.accessToken` rather than duplicating raw strings). Never store non-token IDs (such as `model.id`) in `setAccessToken(...)`—use `setUserId(...)`.
   - If `storage_resources/` does not exist yet (e.g., `local_storage: none` was chosen initially), create `local_keys.dart` (`LocalKeys`) and the storage client inside `lib/common/resources/storage_resources/`, referencing `LocalKeys` for all read/write/delete operations.
8. **Network & API Endpoints (`lib/common/resources/network_resources/`):**
   - **NEVER** instantiate `Dio()` or `http.Client()` directly or hardcode endpoint URLs/paths in datasources, repositories, controllers, or UI code:
     - WRONG: `_restClient.get('/orders')`, `_restClient.get('/orders/\$id')`, `_restClient.post('/api/v1/login', data: ...)`
     - RIGHT: `_restClient.get(APIEndpoints.getOrdersEndPoint)`, `_restClient.get(APIEndpoints.getOrderByIdEndPoint(id))`
   - **ALWAYS** inject `RestClient` (`rest_client/rest_client.dart`), keep network clients UI-free (throw `const NoInternetException()` when offline—never call `showToastNotification(...)` or return `null` from `RestClient`), guard response-body logging with `kDebugMode`, validate upload payloads (`FormData` / `http.MultipartRequest`), avoid circular imports between `DioInterceptor` and `DioClient`, and read endpoint paths exclusively from `APIEndpoints` (`lib/common/resources/network_resources/api_endpoints.dart`).
   - When adding a new method with an endpoint, pass `--endpoint "/path"` (or `--endpoint "/path/{id}"`) to `cleanforge method` so it registers the entry inside the feature's `// [CLEANFORGE:<feature>:START/END]` block in `api_endpoints.dart` and wires the datasource automatically.
   - When modifying or updating an existing endpoint, update **only** the entry inside that feature's `// [CLEANFORGE:<feature>:START/END]` block in `lib/common/resources/network_resources/api_endpoints.dart` while preserving the scoped markers for clean removal.
9. **Clean Architecture Dependency Rule & Flutter Lifecycle:**
   - Enforce strict layer direction: `presentation` -> `domain` <- `data`. The `domain` layer must **NEVER** import `package:flutter/material.dart`, `data` models, or HTTP/storage packages.
   - DataSources depend only on `RestClient` (never `package:dio/dio.dart`), rethrow `NoInternetException` and `APIException`, and return DTO Models using composition (`toEntity()`, never `extends Entity`).
   - Repositories `implements` domain repository interfaces (never `extends`), map `NoInternetException` -> `NetworkFailure`, `e.isUnauthorized` -> `UnauthorizedFailure`, `APIException` -> `ServerFailure(message, statusCode)`, and `StorageException` -> `CacheFailure`.
   - Entities, `Failure`s, and `Result` (`Success`/`Err`) must be immutable with `const` constructors and value equality (`==` / `hashCode`).
   - Keep state classes (`Cubit`, `Bloc`, `GetxController`, `Notifier`) free of UI side effects like `showToastNotification(...)`; emit error states and trigger toasts from listeners (`BlocListener` / `ref.listen`). Always guard `Cubit.emit(...)` with `if (isClosed) return;` after `await`.
   - In `app_binding.dart` (GetX), keep `void dependencies()` synchronous; load persisted theme mode via `ThemeController.loadThemeFromStorage()` in `main.dart`.
   - Properly dispose `TextEditingController`, `ScrollController`, `FocusNode`, and stream subscriptions (never allocate a new `FocusNode()` just to dismiss the keyboard); guard `BuildContext` usage across `async` gaps with `mounted` checks; use `const` constructors wherever possible.
10. **Documentation Maintenance & Production Standards:**
   - **Update docs in the same change:** Whenever you add, modify, or remove a feature, route, `APIEndpoints` entry, model field, config option, environment variable, or dependency, update the relevant project docs (`README.md`, `CHANGELOG.md`, `docs/`, and Dart doc comments) before finishing.
   - **Single source of truth:** Keep code, `cleanforge.yaml`, and docs strictly in sync. Verify every documented command, file path, route constant, and endpoint example exists in the repository; never copy stale examples or speculate about unimplemented behavior.
   - **Public API Dartdoc (`///`):** Add concise, behavior-focused `///` doc comments to public classes, entities, repositories, use cases, services, controllers/cubits/blocs/notifiers, and non-trivial methods—covering intent, parameters, return values, and thrown exceptions/failures. Avoid noisy comments that merely repeat the symbol name.
   - **Keep a Changelog (`CHANGELOG.md`):** Record user-visible or architectural changes under `## [Unreleased]` using standard categories (`Added`, `Changed`, `Deprecated`, `Removed`, `Fixed`, `Security`). Follow Semantic Versioning for releases.
   - **Feature & API documentation (`README.md` / `docs/`):** Keep `README.md` setup instructions, prerequisites, run/test commands, and feature overview current. Document non-obvious architectural decisions or trade-offs as short ADRs under `docs/adr/` (context, decision, consequences) when introducing new patterns, dependencies, or layer exceptions.
   - **Clean up obsolete docs:** When removing or refactoring a feature (e.g., via `cleanforge remove <feature_name>`), remove or update stale references, dead links, and outdated diagrams or screenshots.
   - **Security hygiene in docs:** **NEVER** write real API keys, tokens, passwords, signing keys, or production credentials in documentation or code examples; always use clearly marked placeholders (e.g., `<API_KEY>`, `<BASE_URL>`).

## 5. Complete CLI Command Reference
- `cleanforge --help` / `cleanforge <command> --help`: show usage and command options.
- `cleanforge --version` / `cleanforge -v`: print the installed CLI version.
- `cleanforge --verbose`: enable detailed shell-command logging.
- `cleanforge completion` / `cleanforge completion install`: generate or install shell tab-completion scripts.
- `cleanforge update`: update `cleanforge_cli` to the latest version.
- `cleanforge create <project_name> [options]`: create or initialize a CleanForge Flutter project.
  - `--preset production|riverpod|rapid`
  - `--org <reverse_domain>` (e.g., `com.mycompany`)
  - `--flutter-version 3.50.2|3.47.9|3.44.9|system`
  - `--state|--state-management cubit|bloc|riverpod|getx`
  - `--router go_router|auto_route`
  - `--http dio|http`
  - `--serialization dart3|freezed|json_serializable`
  - `--local-storage none|shared_preferences|hive_ce`
  - `--error-handling result|fpdart`
  - `--lean / --no-lean`, `--ai-rules / --no-ai-rules`, `--interactive / --no-interactive`
  - `--mode new_project|existing_project`, `--package-name`, `--description`, `--platforms`, `--on-conflict`, `--yes`
- `cleanforge feature <snake_case_name> [options]`: scaffold a feature and wire it.
  - `--name`, `--lean / --no-lean`, `--tests / --no-tests`, `--skip-existing`, `--dry-run`
- `cleanforge method <feature_name> <camelCaseMethod> [options]`: evolve an existing feature vertically and register its endpoint in `APIEndpoints`.
  - `--return/-r`, `--params/-p`, `--http get|post|put|patch|delete`, `--endpoint/-e "<path>"` (supports `{var}`, `:var`, `\$var`), `--dry-run`, `--interactive / --no-interactive`
  - PowerShell: `cleanforge --% method <feature_name> <methodName> --return "<Type>" --params "<Type name>" --endpoint "/path/{id}"`
- `cleanforge remove <feature_name> [--force/-f]`: delete a feature (including `home`) and strip its scoped wiring.
- `cleanforge sync-rules [--force/-f]`: regenerate CLAUDE.md, GEMINI.md, Cursor rules, Agent Skill, and workspace MCP configs from `cleanforge.yaml`.
- `cleanforge mcp`: start the native stdio JSON-RPC 2.0 Model Context Protocol server for AI IDE integrations.
- `cleanforge mcp install [--global] [--client <name>]`: install or merge MCP server configs for Claude, Cursor, Gemini, Antigravity, or VS Code.

Useful `dart`/`flutter` commands:
- `dart format .`
- `dart analyze --fatal-infos`
- `dart test`
- `dart test test/path/to/test.dart`
- `flutter pub get`
- `flutter run`

## 6. MCP Integration
When the CleanForge MCP server is available, prefer its tools over reimplementing scaffolding or architecture edits.

The server is started with:

```bash
cleanforge mcp
```

Configure AI IDE clients as a stdio MCP server with command `cleanforge` and arguments `["mcp"]`.

Available MCP tools:
- `inspect_architecture`: inspect `pubspec.yaml`, `cleanforge.yaml`, `lib/features/`, and AI rule files for an existing project.
- `create_project`: scaffold a new project non-interactively with the selected preset, `org`, and architecture options.
- `generate_feature`: scaffold and wire a new feature using the active project configuration.
- `add_method`: add a vertical-slice method across Data, Domain, Presentation, DI, and Tests using AST edits.
- `remove_feature`: remove a feature and strip only its feature-scoped wiring blocks.

MCP workflow rules:
- Call `inspect_architecture` before making project-wide or feature decisions.
- Use `generate_feature`, `add_method`, and `remove_feature` instead of manually recreating or deleting generated architecture slices.
- Use `create_project` instead of manually assembling a new CleanForge project.
- Pass paths as project roots, not paths to individual files.
- Use snake_case feature/project names and camelCase method names exactly as the CLI requires.
- Treat MCP tool errors and validation failures as authoritative; fix the input or project state instead of bypassing the tool.
- MCP must not be started as a shell command from inside an implementation when the MCP server is already connected to the IDE.
- MCP tool execution must preserve `cleanforge.yaml`, scoped `CLEANFORGE` markers, `// TODO(ai):` anchors, and generated build outputs.

## 7. Step-by-Step AI Implementation Workflow
1. Confirm the project root contains `pubspec.yaml` and `cleanforge.yaml`.
2. If MCP is connected, call `inspect_architecture`; otherwise inspect `lib/app/`, `lib/common/`, and `lib/routes/` to discover existing theme tokens, resources, validators, and shared widgets.
3. Use the MCP tool or CLI command for project, feature, method, removal, or rule operations before manual implementation.
4. Search only newly generated or modified files for `// TODO(ai):` anchors.
5. Implement domain contracts first, then data mapping, then datasources/repositories, then presentation (keeping `*_page.dart` thin and extracting widgets to `presentation/widgets/` or `lib/common/widgets/`), then tests.
6. Use real feature names and package imports; do not leave placeholder identifiers, endpoints, hardcoded styles/sizes/keys, or TODO markers unresolved.
7. Regenerate code when annotations require it.
8. Update affected documentation (`README.md`, `CHANGELOG.md`, `docs/`, and `///` doc comments for new/changed public APIs) and remove stale references.
9. Run formatting, analysis, tests, and any relevant build or dry-run command.

Implementation order:
1. Domain Entity fields and immutable constructor/equality behavior.
2. Data Model fields, JSON mapping, `fromJson`, `toJson`, and `toEntity()`.
3. Remote/Local DataSource endpoint (`APIEndpoints`), parameters, response parsing, cache key (`LocalKeys`), and error behavior.
4. Repository interface and implementation.
5. UseCase (strict mode only), DI registration, Cubit/Bloc/Riverpod/GetX state, and thin UI pages + extracted widgets using `AppTextStyles`, `AppTheme`, `AppSizes`, `AppGaps`, `AppColors`, `AppStrings`, `AppIcons`, `AppRouter`, and `Validators`.
6. Unit/widget tests covering success, failure/loading/empty states, and parameter mapping.
7. Documentation updates: `///` doc comments on public APIs, `README.md` (setup/features/commands), `CHANGELOG.md` (`[Unreleased]`), and `docs/` for architectural decisions.

Follow stack-specific conventions:
$errorConvention$buildRunnerConvention
- **Dart/Flutter:** Preserve null safety, formatting, const constructors, immutable state, and type-safe generics.
- **Naming:** feature names and directories use snake_case; method names use camelCase; classes use PascalCase.
- **Imports:** use the package import style for cross-directory imports; do not use relative imports to escape the feature boundary.
- **Async errors:** catch errors at the Data/Repository boundary and expose typed failures or `Result` values to presentation.
- **UI:** separate widgets from state/controllers, show explicit loading/error/empty states, and keep business logic out of widgets.

## 8. Verification and Completion Bar
Before finishing an implementation, verify:
- `cleanforge feature --dry-run` or `cleanforge method --dry-run` was used when previewing a scaffold/evolution.
- `dart format .` has been run on changed Dart files.
- `dart analyze --fatal-infos` reports no new errors or warnings.
- The focused test suite passes; run `dart test` for final cross-project verification.
- Build runner output is committed/generated as required by the active serialization/router/state stack.
- Every `TODO(ai):` anchor in the edited slice has been replaced or intentionally satisfied.
- No raw route string literals exist in navigation calls (`context.go('/...')`, `context.push('/...')`, etc.); all navigation uses `AppRoutes.<name>`.
- No raw endpoint string literals exist in `_restClient.<verb>('/...')` calls; all endpoints are defined in `APIEndpoints` inside scoped `CLEANFORGE` markers and referenced via `APIEndpoints.<name>`.
- No feature marker, temporary file, placeholder endpoint, hardcoded style/color/size/cache-key, or duplicate scoped block remains.
- Feature removal remains reversible and does not affect neighboring features.
- Affected docs (`README.md`, `CHANGELOG.md` under `[Unreleased]`, `docs/`, and `///` doc comments on new/changed public APIs) are updated, accurate, free of dead links, and contain no real secrets or tokens.

Do not report success unless the changed code is formatted and validated with the smallest relevant test command.
''';
  }
}
