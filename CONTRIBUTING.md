# Contributing to CleanForge CLI

Thank you for your interest in contributing to `cleanforge_cli`!

## Repository Layout

- `bin/cleanforge.dart`: CLI entrypoint.
- `lib/src/commands/`: CLI subcommands (`create`, `feature`, `method`, `remove`, `sync-rules`, `mcp`, `update`).
- `lib/src/config/`: `cleanforge.yaml` schema, presets, and validation (`CleanforgeConfig`).
- `lib/src/ast/` & `lib/src/generators/`: `package:analyzer` AST offset injection (`MethodSignature`, `AstCodeInjector`, `MethodSliceGenerator`).
- `lib/src/ai/`: Stack-aware AI agent rule generation (`AiRulesGenerator`).
- `lib/src/mcp/`: Stdio JSON-RPC 2.0 MCP server (`McpServer`, `McpToolRegistry`).
- `lib/src/wiring/`: Scoped `// [CLEANFORGE:<feature>:START/END]` block injection and rollback (`ScopedWiring`).
- `bricks/`: Source Mason bricks (`cleanforge` and `cleanforge_feature`) and their pre/post generation hooks.
- `lib/src/bundles/`: Generated Dart Mason bundles compiled from `bricks/`.
- `tool/`: Developer utilities (`build_bundles.dart` and `verify_stacks.dart`).

## Local Development Setup

1. Ensure you have Dart SDK `^3.4.0` installed.
2. Install `mason_cli` globally if you plan to edit Mason bricks:
   ```bash
   dart pub global activate mason_cli
   ```
3. Fetch dependencies:
   ```bash
   dart pub get
   ```

## Modifying Mason Bricks

Whenever you edit any template, `brick.yaml`, or hook inside `bricks/cleanforge/` or `bricks/cleanforge_feature/`, you **must** regenerate the bundled Dart files:

```bash
dart run tool/build_bundles.dart
```

## Verification Checklist

Before opening a pull request, run the full verification suite:

```bash
dart format --output=none --set-exit-if-changed .
dart analyze --fatal-infos
dart test --timeout 10m 
dart run tool/verify_stacks.dart
dart compile exe bin/cleanforge.dart -o build/cleanforge
dart pub publish --dry-run
```

## Pull Request Guidelines

- Keep changes focused and include unit or integration tests for new behavior.
- Never write non-JSON-RPC output to `stdout` in `lib/src/mcp/` or during `cleanforge mcp` execution.
- Reuse existing generators (`CreateCommand`, `FeatureCommand`, `MethodSliceGenerator`, `RemoveCommand`, `AiRulesGenerator`) rather than duplicating scaffolding logic.
