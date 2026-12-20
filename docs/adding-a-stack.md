# Adding a New Stack Option

This checklist walks through adding a new option for state management, routing, HTTP client, local storage, serialization, or error handling in `cleanforge_cli`.

## 1. Configuration & CLI Flags
- **`lib/src/config/cleanforge_config.dart`**:
  - Add the new value to the matching `allowed*` list (e.g., `allowedStates`, `allowedRouters`, `allowedHttps`, `allowedLocalStorages`, `allowedSerializations`, `allowedErrorHandlings`).
  - Add a corresponding derived boolean in `toMasonVars()` (e.g., `is_<option>`).
  - Update `needsBuildRunner` if the new option requires `build_runner`.
- **`lib/src/commands/create_command.dart`**:
  - Add the option to the CLI flag `allowed` list and interactive wizard prompt.

## 2. Brick Metadata & `pubspec.yaml` Template
- **`bricks/cleanforge/brick.yaml`**:
  - Document the new option value in the matching variable description (and `values` list for enums like `state_management`).
- **`bricks/cleanforge/__brick__/{{project_name}}/pubspec.yaml`**:
  - Add the required dependencies / dev_dependencies guarded by `{{#is_<option>}}...{{/is_<option>}}`.

## 3. Core Abstraction & Starter Templates
- **`bricks/cleanforge/__brick__/{{project_name}}/lib/`**:
  - Add the core adapter (e.g., HTTP client under `common/resources/network_resources/`, storage adapter under `common/resources/storage_resources/`, router under `routes/`, or DI setup under `app/di/`).
  - Update `bricks/cleanforge/hooks/post_gen.dart` if unused files need to be pruned or renamed.

## 4. Feature Slice Template
- **`bricks/cleanforge_feature/__brick__/`**:
  - Add or update the corresponding feature files (for a new state manager, add `presentation_<state>/` and a paired unit test under `test/features/{{feat.snakeCase()}}/`).

## 5. Scoped Wiring & AST Evolution
- **`lib/src/wiring/scoped_wiring.dart`**:
  - Add or update the DI / route / endpoint wiring block so `cleanforge feature` and `cleanforge remove` stay symmetrical and reversible.
- **`lib/src/generators/method_slice_generator.dart`** & **`lib/src/ast/ast_code_injector.dart`**:
  - Ensure `cleanforge method` can inject methods cleanly into the new layer/class structure.

## 6. AI Rules & Documentation
- **`lib/src/ai/ai_rules_generator.dart`**:
  - Update the generated `SKILL.md`, `CLAUDE.md`, `GEMINI.md`, and `.cursor/rules/cleanforge.mdc` instructions so AI agents understand the new option.
- **`README.md`**:
  - Update the command reference table and `cleanforge.yaml` schema snippet.

## 7. Bundle & Verify
1. Recompile Mason bundles:
   ```bash
   dart run tool/build_bundles.dart
   ```
2. Add or update unit/integration tests under `test/`.
3. Add the new option to `tool/verify_stacks.dart` and run:
   ```bash
   dart format --output=none --set-exit-if-changed .
   dart analyze --fatal-infos
   dart test
   dart run tool/verify_stacks.dart
   ```
