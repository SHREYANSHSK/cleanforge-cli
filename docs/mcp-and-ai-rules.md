# MCP Server & AI Rules

CleanForge ships a native stdio Model Context Protocol (MCP) server (`cleanforge mcp`) and a stack-aware AI rules generator (`AiRulesGenerator`) so AI coding agents follow the exact architecture of the generated project.

## The `stdout` JSON-RPC 2.0 Invariant

When `cleanforge mcp` runs over stdio:
- **`stdout` is strictly reserved for JSON-RPC 2.0 messages.**
- Never call `print()`, `stdout.writeln()`, or emit Mason progress banners on `stdout` inside `lib/src/mcp/` or any command path invoked by MCP tools.
- Route all diagnostic logs, warnings, and errors to **`stderr`**.

Violating this invariant breaks MCP clients (Claude Code, Cursor, Gemini CLI, etc.) immediately because they cannot parse non-JSON bytes on `stdout`.

## MCP Server Architecture

| File | Responsibility |
| :--- | :--- |
| `lib/src/commands/mcp_command.dart` | Starts `McpServer` over stdin/stdout |
| `lib/src/commands/mcp_install_command.dart` | CLI wrapper for `cleanforge mcp install` |
| `lib/src/mcp/mcp_server.dart` | JSON-RPC 2.0 framing, lifecycle, and error handling |
| `lib/src/mcp/mcp_tool_contract.dart` | Tool names, descriptions, and JSON input schemas |
| `lib/src/mcp/mcp_tool_registry.dart` | Maps MCP tool calls directly to existing CLI services |
| `lib/src/mcp/mcp_config_installer.dart` | Non-destructive JSON config merging across IDEs |

### Exposed MCP Tools
Each tool delegates to existing CLI services rather than duplicating scaffolding logic:
- `inspect_architecture` — Reads `pubspec.yaml`, `cleanforge.yaml`, `lib/features/`, and AI rule status.
- `create_project` — Scaffolds a new project non-interactively.
- `generate_feature` — Scaffolds and wires a new feature slice.
- `add_method` — Injects a vertical-slice method across layers via `MethodSliceGenerator` / `AstCodeInjector`.
- `remove_feature` — Deletes a feature and strips its scoped wiring blocks.

## Non-Destructive Config Merging (`McpConfigInstaller`)

`cleanforge create`, `cleanforge sync-rules`, and `cleanforge mcp install` register the `cleanforge` server entry inside:
- `.mcp.json`
- `.cursor/mcp.json`
- `.gemini/settings.json`
- `.agents/mcp_config.json`

`McpConfigInstaller` parses any existing JSON file, preserves unrelated servers and settings, and only adds or updates the `cleanforge` entry.

## Keeping AI Rules Aligned (`AiRulesGenerator`)

`lib/src/ai/ai_rules_generator.dart` generates four synchronized rule files tailored to the project's `cleanforge.yaml`:
- `.agents/skills/cleanforge/SKILL.md`
- `CLAUDE.md`
- `GEMINI.md`
- `.cursor/rules/cleanforge.mdc`

These rules stay aligned with the starter project layout:
- `lib/common/core/theme/` (`AppTheme`, `ThemeController`, `widget_themes/`)
- `lib/common/core/utils/` (`errors/`, `helpers/`, `logger/`, `navigator_observer/`, `type_def/`, `use_cases/`, `validators/`)
- `lib/common/resources/` (`app_resources/`, `multimedia_resources/`, `network_resources/`, `secure_storage_resources/`, `storage_resources/`)
- `lib/common/widgets/` (shared cross-feature UI widgets)
- `lib/features/<name>/presentation/widgets/` (feature-local extracted widgets)

Whenever you change a generated folder path, token class, or CLI command, update `AiRulesGenerator` in the same PR and run `cleanforge sync-rules` tests.
