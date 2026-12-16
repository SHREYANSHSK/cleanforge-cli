# CleanForge CLI (`cleanforge_cli`)

A standalone Dart CLI and native MCP server for **Clean Architecture Flutter** scaffolding, `package:analyzer` AST method evolution, reversible feature wiring, and stack-aware AI coding agent guardrails.

---

## Features

- **Multi-Stack Project Scaffolding (`cleanforge create`)**: Interactive wizard or preset shortcuts (`production`, `riverpod`, `rapid`) supporting **Cubit, BLoC, Riverpod, GetX**, **GoRouter / AutoRoute**, **Dio / HTTP**, **Dart 3 / Freezed / json_serializable**, **Shared Preferences / Hive CE / None**, **Flutter Secure Storage**, **Result / fpdart**, and **Lean Domain** mode.
- **Flutter SDK Pinning**: Supports pinned Flutter SDK versions (`3.50.2`, `3.47.9`, `3.44.9`) via `.fvmrc` or `system` Flutter.
- **Silent Config-Driven Features (`cleanforge feature`)**: Reads `cleanforge.yaml`, scaffolds Data/Domain/Presentation layers + paired unit tests, and injects idempotent `// [CLEANFORGE:<feature>:START/END]` wiring blocks.
- **AST Vertical-Slice Method Evolution (`cleanforge method`)**: Uses `package:analyzer` AST offset injection to add a new method end-to-end across Remote DataSource, Domain Repository, Repository Impl, UseCase, DI, Presentation (Cubit/BLoC/Riverpod/GetX), and Unit Tests.
- **Exact Feature Rollback (`cleanforge remove`)**: Deletes feature directories and strips only that feature's scoped wiring blocks without touching neighboring features.
- **AI Agent Guardrails (`cleanforge sync-rules`)**: Generates stack-aware `CLAUDE.md`, `GEMINI.md`, `.cursor/rules/cleanforge.mdc`, and `.agents/skills/cleanforge/SKILL.md`, plus `// TODO(ai):` implementation anchors and workspace MCP configs.
- **Native Stdio MCP Server (`cleanforge mcp`)**: Zero-dependency JSON-RPC 2.0 server (`2024-11-05`) for Claude Code, Cursor, Gemini CLI, and Antigravity.
- **Self-Update & Shell Completion (`cleanforge update`, `cleanforge completion`)**: Upgrade via `pub_updater` and enable tab completion for bash, zsh, and fish.

---

## Installation

### Option 1: Install via Dart Pub (Recommended)

```bash
dart pub global activate cleanforge_cli
```

Ensure `$HOME/.pub-cache/bin` is on your `PATH`.

### Option 2: Download Standalone Native Binary

Pre-compiled native binaries (`cleanforge-linux-x64`, `cleanforge-macos-arm64`, `cleanforge-macos-x64`, `cleanforge-windows-x64.exe`) and `.sha256` checksums are published on the [GitHub Releases](https://github.com/SHREYANSHSK/cleanforge-cli/releases) page.

```bash
# Example (macOS arm64 / Linux x64)
curl -L -o cleanforge https://github.com/SHREYANSHSK/cleanforge-cli/releases/latest/download/cleanforge-linux-x64
chmod +x cleanforge
sudo mv cleanforge /usr/local/bin/cleanforge
```

---

## Quickstart

### Interactive Wizard

```bash
cleanforge create my_app
```

### Presets

```bash
# Production: Cubit + GoRouter + Dio + Dart 3 + Result
cleanforge create my_app --preset production

# Riverpod: Riverpod + GoRouter + Dio + Freezed + Result
cleanforge create my_app --preset riverpod

# Rapid: GetX + GoRouter + Dio + Dart 3 + Lean Domain + Result
cleanforge create my_app --preset rapid
```

### Custom Non-Interactive Flags

```bash
cleanforge create my_app \
  --no-interactive \
  --state bloc \
  --router auto_route \
  --http http \
  --serialization freezed \
  --local-storage hive_ce \
  --error-handling fpdart \
  --lean
```

### `cleanforge.yaml` Schema

`cleanforge create` persists your project architecture in `cleanforge.yaml`:

```yaml
flutter_version: 3.50.2
state: cubit                # cubit | bloc | riverpod | getx
router: go_router           # go_router | auto_route
http: dio                   # dio | http
serialization: dart3        # dart3 | freezed | json_serializable
local_storage: none         # none | shared_preferences | hive_ce
error_handling: result      # result | fpdart
lean_domain: false          # true omits UseCase classes
generate_rules: true        # true generates AI agent rule files
```

---

## Commands

| Command | Description |
| :--- | :--- |
| `cleanforge create <project_name>` | Scaffold a new Clean Architecture Flutter project. |
| `cleanforge feature <feature_name>` | Add a feature slice (`--tests`/`--no-tests`, `--lean`, `--skip-existing`, `--dry-run`). |
| `cleanforge method <feature> <method>` | Inject a vertical-slice method (`--return`, `--params`, `--http`, `--dry-run`). |
| `cleanforge remove <feature_name>` | Remove a feature and strip its scoped DI/route/endpoint blocks (`--force`). |
| `cleanforge sync-rules [--force]` | Regenerate `CLAUDE.md`, `GEMINI.md`, Cursor rules, and Agent Skills from `cleanforge.yaml`. |
| `cleanforge mcp` | Start the stdio JSON-RPC 2.0 MCP server. |
| `cleanforge mcp install` | Install or merge MCP server configs (`--global`, `--client`). |
| `cleanforge update` | Update `cleanforge_cli` to the latest version on `pub.dev`. |
| `cleanforge completion` | Generate or install shell tab-completion scripts. |

### Shell Tab Completion

```bash
# Install completion automatically for your active shell
cleanforge completion install
```

Or add the completion script manually for **bash**, **zsh**, or **fish**:

```bash
# Bash (~/.bashrc)
eval "$(cleanforge completion bash)"

# Zsh (~/.zshrc)
eval "$(cleanforge completion zsh)"

# Fish (~/.config/fish/config.fish)
cleanforge completion fish | source
```

---

## AI IDE & MCP Server Setup

**Zero-config setup:** `cleanforge create` and `cleanforge sync-rules` automatically generate and merge workspace MCP configuration files (`.mcp.json`, `.cursor/mcp.json`, `.gemini/settings.json`, and `.agents/mcp_config.json`) alongside AI rule files—no manual JSON editing required.

For existing projects or user-wide configuration, run `cleanforge mcp install`:

```bash
# Configure workspace MCP files in an existing Flutter project
cleanforge mcp install

# Configure global user-level MCP files across all supported AI IDEs/CLIs
cleanforge mcp install --global

# Target specific clients (claude, cursor, gemini, antigravity, vscode)
cleanforge mcp install --client vscode
cleanforge mcp install --global --client claude --client cursor
```

When opening your IDE, click **Approve / Enable** once if prompted to activate the CleanForge MCP server. `cleanforge mcp install` preserves all existing servers and settings in your config files and resolves the `cleanforge` executable path for GUI IDEs.

Run `cleanforge mcp` over stdio to let AI coding agents inspect your architecture, scaffold projects/features, inject vertical-slice methods via AST, and remove features safely.

### Exposed MCP Tools

- `inspect_architecture`: Reads `pubspec.yaml` and `cleanforge.yaml`, lists `lib/features/`, and checks AI rule files.
- `create_project`: Scaffolds a new CleanForge Flutter project non-interactively.
- `generate_feature`: Scaffolds and wires a new feature slice.
- `add_method`: Injects a vertical-slice method across all architectural layers using `package:analyzer` AST.
- `remove_feature`: Deletes a feature and strips its scoped wiring blocks.

### Client Configurations

**Claude Code (`.mcp.json` or `~/.claude.json`):**

```json
{
  "mcpServers": {
    "cleanforge": {
      "command": "cleanforge",
      "args": ["mcp"]
    }
  }
}
```

**Cursor (`.cursor/mcp.json`):**

```json
{
  "mcpServers": {
    "cleanforge": {
      "command": "cleanforge",
      "args": ["mcp"]
    }
  }
}
```

**Gemini CLI (`~/.gemini/settings.json`):**

```json
{
  "mcpServers": {
    "cleanforge": {
      "command": "cleanforge",
      "args": ["mcp"]
    }
  }
}
```

**Antigravity (`mcp_config.json`):**

```json
{
  "mcpServers": {
    "cleanforge": {
      "command": "cleanforge",
      "args": ["mcp"]
    }
  }
}
```

---

## Contributing & License

Contributions are welcome! Please read [CONTRIBUTING.md](CONTRIBUTING.md) before opening a pull request.

Licensed under the [MIT License](LICENSE).
