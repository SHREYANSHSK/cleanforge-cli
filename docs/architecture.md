# CleanForge CLI Architecture

This document provides a high-level overview of how `cleanforge_cli` turns CLI flags or MCP requests into Clean Architecture Flutter projects, reversible feature slices, AST-injected methods, and synchronized AI agent rules.

## End-to-End Data Flow

```text
  User / CI / AI Agent
     │            │
     │ CLI args   │ JSON-RPC 2.0 (stdio)
     ▼            ▼
bin/cleanforge.dart   McpServer (lib/src/mcp/mcp_server.dart)
     │                     │
     ▼                     ▼
CleanforgeCommandRunner   McpToolRegistry (delegates to CLI services)
     │
     ├──► CleanforgeConfig (cleanforge.yaml parser, presets, validation)
     │
     ├──► FlutterSdkManager (resolves Flutter/FVM & Dart SDK constraints)
     │
     ├──► Mason Bundles (lib/src/bundles/*.dart, compiled from bricks/)
     │       └── pre_gen.dart ──► generate ──► post_gen.dart
     │
     ├──► ScopedWiring (lib/src/wiring/scoped_wiring.dart)
     │       └── // [CLEANFORGE:<feature>:START/END] blocks
     │           in service_locator.dart, app_router.dart,
     │           app_routes.dart, and api_endpoints.dart
     │
     ├──► AstCodeInjector + MethodSliceGenerator
     │       └── package:analyzer AST offset injection across layers & tests
     │
     └──► AiRulesGenerator + McpConfigInstaller
             └── CLAUDE.md, GEMINI.md, .cursor/rules/cleanforge.mdc,
                 .agents/skills/cleanforge/SKILL.md, and IDE MCP configs
```

## Core Components

### 1. CLI Entrypoint & Runner
- **`bin/cleanforge.dart`**: Thin executable entrypoint that passes arguments to `CleanforgeCommandRunner`.
- **`lib/src/command_runner.dart`**: Registers all subcommands (`create`, `feature`, `method`, `remove`, `sync-rules`, `mcp`, `update`), global flags (`--help`, `--version`, `--verbose`), and shell completion support.

### 2. Configuration (`CleanforgeConfig`)
- **`lib/src/config/cleanforge_config.dart`**: Strongly typed representation of `cleanforge.yaml`.
- Validates `org`, `flutter_version`, `state`, `router`, `http`, `serialization`, `local_storage`, `error_handling`, `lean_domain`, and `ai.generate_rules`.
- Provides presets (`production`, `riverpod`, `rapid`), legacy GetX fallback (`CleanforgeConfig.legacyDefaults`), and `toMasonVars()` which expands settings into derived boolean flags (`is_cubit`, `is_bloc_family`, `is_freezed`, `uses_build_runner`, etc.) for Mason templates.

### 3. SDK Management (`FlutterSdkManager`)
- **`lib/src/utils/flutter_sdk_manager.dart`**: Maps pinned Flutter versions (`3.50.2`, `3.47.9`, `3.44.9`, or `system`) to Dart SDK constraints, manages `.fvmrc`, and resolves whether to invoke `flutter` or `fvm flutter`.

### 4. Bundled Mason Bricks
- Source templates and hooks live in `bricks/cleanforge/` and `bricks/cleanforge_feature/`.
- Compiled Dart bundles live in `lib/src/bundles/cleanforge_bundle.dart` and `lib/src/bundles/cleanforge_feature_bundle.dart`.
- Each brick runs explicit **`pre_gen.dart` → generate → `post_gen.dart`** hooks. See [Bricks & Bundling](bricks-and-bundling.md).

### 5. Reversible Wiring (`ScopedWiring`)
- **`lib/src/wiring/scoped_wiring.dart`**: Injects feature DI registrations, routes, and API endpoint constants inside `// [CLEANFORGE:<feature>:START]` and `// [CLEANFORGE:<feature>:END]` markers.
- Enables exact, non-destructive removal when running `cleanforge remove <feature>`.

### 6. Day-2 AST Evolution (`AstCodeInjector` & `MethodSliceGenerator`)
- **`lib/src/ast/method_signature.dart`**: Parses typed method signatures passed to `cleanforge method`.
- **`lib/src/ast/ast_code_injector.dart`**: Uses `package:analyzer` to compute exact AST insertion offsets instead of fragile regexes.
- **`lib/src/generators/method_slice_generator.dart`**: Coordinates vertical-slice method injection across remote datasource, domain repository, repository implementation, use case (in strict mode), DI/wiring, presentation, and paired unit tests.

### 7. AI Rules & MCP Server
- **`lib/src/ai/ai_rules_generator.dart`**: Generates synchronized `CLAUDE.md`, `GEMINI.md`, `.cursor/rules/cleanforge.mdc`, and `.agents/skills/cleanforge/SKILL.md` tailored to the active `cleanforge.yaml`.
- **`lib/src/mcp/mcp_server.dart`**: Stdio JSON-RPC 2.0 server (`cleanforge mcp`).
- **`lib/src/mcp/mcp_tool_registry.dart` & `mcp_tool_contract.dart`**: Expose `inspect_architecture`, `create_project`, `generate_feature`, `add_method`, and `remove_feature` by delegating to existing CLI services.
- **`lib/src/mcp/mcp_config_installer.dart`**: Non-destructively merges CleanForge MCP server entries into `.mcp.json`, `.cursor/mcp.json`, `.gemini/settings.json`, and `.agents/mcp_config.json`.
