# CleanForge CLI (`cleanforge_cli`)

[![CI](https://github.com/SHREYANSHSK/cleanforge-cli/actions/workflows/ci.yml/badge.svg)](https://github.com/SHREYANSHSK/cleanforge-cli/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Dart SDK](https://img.shields.io/badge/Dart-%5E3.4.0-0175C2?logo=dart&logoColor=white)](https://dart.dev)

A standalone Dart CLI and native Model Context Protocol (MCP) server for **Clean Architecture Flutter** scaffolding, `package:analyzer` AST Day-2 evolution, reversible scoped auto-wiring, and synchronized AI coding agent guardrails.

---

## Key Differentiators

- **Multi-Stack Clean Architecture**: Scaffold with **Cubit**, **BLoC**, **Riverpod**, or **GetX**; **GoRouter** or **AutoRoute**; **Dio** or **HTTP**; **Dart 3**, **Freezed**, or **json_serializable**; **Shared Preferences**, **Hive CE**, or **None** (+ **Flutter Secure Storage**); **Result** or **fpdart**; and **Strict** or **Lean** domain layers.
- **Reversible Scoped Auto-Wiring**: Every feature (including the starter `home` feature) is wired into `service_locator.dart`, `app_router.dart`, `app_routes.dart`, and `api_endpoints.dart` inside `// [CLEANFORGE:<feature>:START/END]` blocks, making `cleanforge remove <feature>` exact and non-destructive.
- **AST Day-2 Evolution (`cleanforge method`)**: Uses `package:analyzer` AST offset injection to add a new vertical-slice method across Remote DataSource, Domain Repository, Repository Impl, UseCase, DI, Presentation, and paired Unit Tests with zero marker clutter.
- **Built-In AI Guardrails & Native MCP Server**: Automatically generates synchronized `CLAUDE.md`, `GEMINI.md`, `.cursor/rules/cleanforge.mdc`, and `.agents/skills/cleanforge/SKILL.md` rules, embeds `// TODO(ai):` anchors, and exposes a stdio JSON-RPC 2.0 MCP server (`cleanforge mcp`).
- **Flutter SDK Pinning**: Supports pinned Flutter versions (`3.50.2`, `3.47.9`, `3.44.9`) via `.fvmrc` or `system` Flutter.

---

## Installation

### 1. Global Activation via Dart Pub (Recommended)

```bash
dart pub global activate cleanforge_cli
```

Ensure `$HOME/.pub-cache/bin` (or `%LOCALAPPDATA%\Pub\Cache\bin` on Windows) is on your `PATH`.

### 2. Standalone Precompiled Binaries

Pre-compiled native binaries and `.sha256` checksums are published on [GitHub Releases](https://github.com/SHREYANSHSK/cleanforge-cli/releases):

- **macOS (Apple Silicon)**: `cleanforge-macos-arm64`
- **macOS (Intel)**: `cleanforge-macos-x64`
- **Linux (x64)**: `cleanforge-linux-x64`
- **Windows (x64)**: `cleanforge-windows-x64.exe`

```bash
# macOS / Linux example
curl -L -o cleanforge https://github.com/SHREYANSHSK/cleanforge-cli/releases/latest/download/cleanforge-linux-x64
chmod +x cleanforge
sudo mv cleanforge /usr/local/bin/cleanforge
```

On Windows, download `cleanforge-windows-x64.exe`, rename it to `cleanforge.exe`, and add its directory to your `PATH`.

### 3. Self-Update & Shell Tab Completion

```bash
# Update cleanforge_cli to the latest version on pub.dev
cleanforge update

# Install shell tab completion automatically (bash, zsh, fish)
cleanforge completion install
```

Or source the completion script manually:

```bash
# Bash (~/.bashrc)
eval "$(cleanforge completion bash)"

# Zsh (~/.zshrc)
eval "$(cleanforge completion zsh)"

# Fish (~/.config/fish/config.fish)
cleanforge completion fish | source
```

---

## Global Flags

| Flag | Alias | Description |
| :--- | :--- | :--- |
| `--help` | `-h` | Print usage information for `cleanforge` or any subcommand. |
| `--version` | `-v` | Print the installed CLI version. |
| `--verbose` | — | Enable detailed shell-command and hook logging. |

---

## Complete Command Reference

### `cleanforge create <project_name>`

Scaffold a new Clean Architecture Flutter project (or initialize an existing one), persist `cleanforge.yaml`, pin `.fvmrc`, generate AI agent rules, and configure workspace MCP files.

| Option / Flag | Alias | Values / Format | Default | Description |
| :--- | :--- | :--- | :--- | :--- |
| `--preset` | `-p` | `production`, `riverpod`, `rapid` | — | Architecture preset shortcut (skips interactive wizard). |
| `--org` | `-o` | Reverse-domain (e.g. `com.acme`) | `com.example` | Organization identifier for Android `applicationId` / iOS bundle ID; prompted interactively if omitted. |
| `--flutter-version` | — | `3.50.2`, `3.47.9`, `3.44.9`, `system` | `3.50.2` | Pin Flutter SDK version in `.fvmrc` or use system Flutter. |
| `--state` / `--state-management` | `-s` | `cubit`, `bloc`, `riverpod`, `getx` | `cubit` | State management library. |
| `--router` | — | `go_router`, `auto_route` | `go_router` | Routing library. |
| `--http` | — | `dio`, `http` | `dio` | HTTP client implementation. |
| `--serialization` | — | `dart3`, `freezed`, `json_serializable` | `dart3` | Data model serialization strategy. |
| `--local-storage` | — | `none`, `shared_preferences`, `hive_ce` | `none` | Local key-value/box storage backend. |
| `--error-handling` | — | `result`, `fpdart` | `result` | Error handling strategy (`Result<T>` vs `Either<Failure, T>`). |
| `--lean` / `--no-lean` | — | Boolean flag | `--no-lean` | Omit domain `UseCase` classes (`lean_domain: true`). |
| `--ai-rules` / `--no-ai-rules` | — | Boolean flag | `--ai-rules` | Generate AI rule files and workspace MCP configs. |
| `--interactive` / `--no-interactive` | — | Boolean flag | `--interactive` | Run interactive setup wizard when `--preset` is omitted. |
| `--mode` | `-m` | `new_project`, `existing_project` | `new_project` | Create a new Flutter project or add CleanForge to an existing one. |
| `--package-name` | — | `snake_case` | Auto-detected | Package name used in Dart `package:` imports. |
| `--description` | `-d` | String | `"A new Flutter project..."` | Project description passed to `flutter create`. |
| `--platforms` | — | Comma-separated (`ios,android,web,macos,windows,linux`) | `ios,android` | Target platforms for `flutter create`. |
| `--yes` | `-y` | Boolean flag | `false` | Override an existing project folder without prompting. |
| `--on-conflict` | — | `overwrite`, `skip`, `prompt`, `append` | `overwrite` | Mason file conflict resolution strategy. |

**Examples:**

```bash
# Interactive setup wizard
cleanforge create my_app

# Production preset with custom organization
cleanforge create my_app --preset production --org com.acme --no-interactive

# Custom non-interactive stack
cleanforge create my_app \
  --no-interactive \
  --org com.acme \
  --state bloc \
  --router auto_route \
  --http http \
  --serialization freezed \
  --local-storage hive_ce \
  --error-handling fpdart \
  --lean
```

---

### `cleanforge feature <feature_name>`

Generate a full Clean Architecture feature slice (`data`, `domain`, `presentation`, and paired unit tests) from `cleanforge.yaml` and wire it into DI, routing, and `api_endpoints.dart`.

| Option / Flag | Alias | Default | Description |
| :--- | :--- | :--- | :--- |
| `--name` | `-n` | Positional arg | Alternative way to pass the `snake_case` feature name. |
| `--lean` / `--no-lean` | — | From `cleanforge.yaml` | Override `lean_domain` for this feature. |
| `--tests` / `--no-tests` | — | `--tests` | Generate paired unit tests under `test/features/<feature>/`. |
| `--skip-existing` | — | `false` | Skip existing files instead of overwriting. |
| `--dry-run` | — | `false` | Preview generated/modified files without writing to disk. |

**Examples:**

```bash
cleanforge feature orders
cleanforge feature payments --dry-run
cleanforge feature profile --lean --no-tests
```

---

### `cleanforge method <feature_name> <method_name>`

Inject a new vertical-slice method across an existing feature's `APIEndpoints`, Remote DataSource, Domain Repository, Repository Impl, UseCase (if strict domain), DI, Presentation (Cubit/BLoC/Riverpod/GetX), and Unit Tests using `package:analyzer` AST.

| Option / Flag | Alias | Values / Format | Default | Description |
| :--- | :--- | :--- | :--- | :--- |
| `--return` | `-r` | Dart type (e.g. `List<OrderEntity>`, `bool`, `void`) | `void` | Return type for the method. |
| `--params` | `-p` | Comma-separated `Type name` pairs | `""` | Method parameter list (e.g. `"String id, int limit"`). |
| `--http` | — | `get`, `post`, `put`, `patch`, `delete` | Inferred from name | HTTP verb for the Remote DataSource & `APIEndpoints` entry. |
| `--endpoint` | `-e` | Path string (e.g. `/orders`, `/orders/{id}`) | `/<feature>/<kebab-method>` | API endpoint path registered in `APIEndpoints` inside the feature's scoped block (supports `{var}`, `:var`, and `$var` path variables). |
| `--dry-run` | — | Boolean flag | `false` | Preview AST edits without modifying files on disk. |
| `--interactive` / `--no-interactive` | — | Boolean flag | `--interactive` | Prompt for missing signature details when run interactively. |

**Examples:**

```bash
# Endpoint without path variable
cleanforge method orders getOrders --return "List<OrderEntity>" --params "int page" --endpoint "/orders"

# Endpoint with path variable (supports {id}, :id, and $id)
cleanforge method orders getOrderById --return "OrderEntity" --params "String id" --endpoint "/orders/{id}" --http get

# Endpoint with path variable + body params (dry run)
cleanforge method orders cancelOrder --return "bool" --params "String orderId, String reason" --endpoint "/orders/{orderId}/cancel" --http post --dry-run
```

---

### `cleanforge remove <feature_name>`

Delete a feature's `lib/features/<feature>/` and `test/features/<feature>/` directories and strip all `// [CLEANFORGE:<feature>:START/END]` blocks from DI, router, and endpoint files. Works for both generated features and the default `home` feature.

| Option / Flag | Alias | Default | Description |
| :--- | :--- | :--- | :--- |
| `--force` | `-f` | `false` | Skip the interactive confirmation prompt. |

**Examples:**

```bash
cleanforge remove orders
cleanforge remove home --force
```

---

### `cleanforge sync-rules`

Regenerate `.agents/skills/cleanforge/SKILL.md`, `CLAUDE.md`, `GEMINI.md`, `.cursor/rules/cleanforge.mdc`, and workspace MCP configuration files from the active `cleanforge.yaml`.

| Option / Flag | Alias | Default | Description |
| :--- | :--- | :--- | :--- |
| `--force` | `-f` | `false` | Overwrite existing AI rule files without prompting. |

**Examples:**

```bash
cleanforge sync-rules --force
```

---

### `cleanforge mcp` & `cleanforge mcp install`

Run the native stdio JSON-RPC 2.0 MCP server (`cleanforge mcp`) or automatically install/merge MCP server entries across supported AI IDEs and CLIs (`cleanforge mcp install`).

| Option / Flag | Alias | Values | Default | Description |
| :--- | :--- | :--- | :--- | :--- |
| `--global` | `-g` | Boolean flag | `false` | Write to user-level global IDE config files instead of the workspace. |
| `--client` | `-c` | `claude`, `cursor`, `gemini`, `antigravity`, `vscode`, `all` | `all` | Target one or more specific AI clients (repeatable). |

**Examples:**

```bash
# Start stdio MCP server (used by AI IDEs)
cleanforge mcp

# Install workspace MCP configs in an existing Flutter project
cleanforge mcp install

# Install global user-level MCP configs for Claude and Cursor
cleanforge mcp install --global --client claude --client cursor

# Install VS Code workspace MCP config (.vscode/mcp.json)
cleanforge mcp install --client vscode
```

---

### `cleanforge update`

Check `pub.dev` for a newer release of `cleanforge_cli` and update the global installation automatically.

```bash
cleanforge update
```

---

## Presets Comparison

| Preset | State | Router | HTTP | Serialization | Local Storage | Error Handling | Domain Mode |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `production` | `cubit` | `go_router` | `dio` | `dart3` | `none` | `result` | Strict (UseCases) |
| `riverpod` | `riverpod` | `go_router` | `dio` | `freezed` | `none` | `result` | Strict (UseCases) |
| `rapid` | `getx` | `go_router` | `dio` | `dart3` | `none` | `result` | Lean (No UseCases) |

---

## `cleanforge.yaml` Schema Reference

`cleanforge create` persists your project configuration in `cleanforge.yaml` at the project root:

```yaml
org: "com.example"
flutter_version: "3.50.2"

architecture:
  state: cubit          # cubit | bloc | riverpod | getx
  router: go_router     # go_router | auto_route
  http: dio             # dio | http
  serialization: dart3  # dart3 | freezed | json_serializable
  local_storage: none   # none | shared_preferences | hive_ce
  error_handling: result # result | fpdart
  lean_domain: false

ai:
  generate_rules: true
```

---

## Generated Project Folder Structure

```text
my_app/
├── .agents/skills/cleanforge/SKILL.md
├── .cursor/rules/cleanforge.mdc
├── .fvmrc
├── CLAUDE.md
├── GEMINI.md
├── cleanforge.yaml
├── lib/
│   ├── app/
│   │   ├── app.dart
│   │   ├── page_not_found.dart
│   │   └── di/                       # service_locator.dart | core_providers.dart | app_binding.dart
│   ├── common/
│   │   ├── core/
│   │   │   ├── theme/                # AppTheme (M3 ColorSchemes), ThemeController, widget_themes/
│   │   │   └── utils/                # errors/, helpers/, logger/, navigator_observer/, type_def/, use_cases/, validators/
│   │   ├── resources/
│   │   │   ├── app_resources.dart
│   │   │   ├── app_resources/        # AppColors (hex), AppGaps, AppGradients, AppSizes (4pt/8pt), AppStrings, AppTextStyles (M3)
│   │   │   ├── multimedia_resources/ # AppIcons, AppImages
│   │   │   ├── network_resources/    # APIEndpoints, NetworkInfo, RestClient (DioClient/HttpClient, NoInternetException)
│   │   │   ├── secure_storage_resources/ # SecureStorageClient
│   │   │   └── storage_resources/    # LocalClient & LocalKeys (when local_storage != none)
│   │   └── widgets/                  # Shared cross-feature UI widgets
│   ├── features/
│   │   └── home/                     # Starter feature (removable via `cleanforge remove home --force`)
│   │       ├── data/                 # datasources/{local,remote}, models, repositories
│   │       ├── domain/               # entities, repositories, usecases (strict mode)
│   │       └── presentation/         # cubit|bloc|providers|bindings+controllers, pages, widgets
│   ├── routes/
│   │   ├── app_routes.dart
│   │   └── app_router.dart
│   └── main.dart
└── test/
    └── features/home/
```

---

## AI Workflow & MCP Setup

1. **Zero-Config Workspace Setup**: `cleanforge create` and `cleanforge sync-rules` automatically write synchronized rule files (`SKILL.md`, `CLAUDE.md`, `GEMINI.md`, `.cursor/rules/cleanforge.mdc`) and workspace MCP configs (`.mcp.json`, `.cursor/mcp.json`, `.gemini/settings.json`, `.agents/mcp_config.json`).
2. **Exposed MCP Tools**:
   - `inspect_architecture`: Reads `pubspec.yaml`, `cleanforge.yaml`, `lib/features/`, and AI rule status.
   - `create_project`: Scaffolds a new project non-interactively.
   - `generate_feature`: Scaffolds and wires a new feature slice.
   - `add_method`: Injects a vertical-slice method across all layers via AST.
   - `remove_feature`: Deletes a feature and strips its scoped wiring blocks.
3. **Architecture Guardrails**: The generated `SKILL.md` and IDE rules instruct AI agents to use `cleanforge` CLI/MCP commands for scaffolding, keep `*_page.dart` thin, extract widgets into `presentation/widgets/` or `lib/common/widgets/`, use `APIEndpoints.<name>` exclusively for API calls (updating paths only inside scoped `CLEANFORGE` markers), use `AppRoutes.<name>` constants for all navigation (e.g. `context.go(AppRoutes.products)` instead of `context.go('/products')`), and strictly reuse `Theme.of(context).textTheme` / `AppTextStyles`, `AppTheme`, `AppSizes`, `AppGaps`, `AppColors`, `AppStrings`, `AppIcons`, `AppRouter`, `Validators`, and `LocalKeys` instead of hardcoding values. Starter templates use pure Material 3 / 4pt–8pt tokens (no `flutter_screenutil`), `kDebugMode`-guarded logging, UI-free network clients normalizing `DioException` and throwing `NoInternetException`, immutable entities/failures/results with value equality, UI-free state controllers, and precompiled `Validators`. Note: `lib/common/resources/` folder paths and `AppStrings` are preserved for compatibility with existing projects and `cleanforge remove`/`method` wiring.

---

## Contributing & Governance

- **[CONTRIBUTING.md](CONTRIBUTING.md)** — Local setup, brick-bundling rule, branching, Conventional Commits, and verification checklist.
- **[Contributor Docs (`docs/`)](docs/architecture.md)** — [Architecture](docs/architecture.md), [Bricks & Bundling](docs/bricks-and-bundling.md), [Adding a Stack](docs/adding-a-stack.md), and [MCP & AI Rules](docs/mcp-and-ai-rules.md).
- **[BENCHAMARKS.md](BENCHAMARKS.md)** — Performance benchmarks.
- **[CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md)** — Contributor Covenant v2.1.
- **[SECURITY.md](SECURITY.md)** — Supported versions and private vulnerability reporting.
- **[SUPPORT.md](SUPPORT.md)** — Where to ask questions, report bugs, or request features.

---
## Author

**Shreyansh Khandelwal**

- GitHub: [@SHREYANSHSK](https://github.com/SHREYANSHSK)
- LinkedIn: [Shreyansh Khandelwal](https://www.linkedin.com/in/shreyansh-khandelwal-383718165?utm_source=share_via&utm_content=profile&utm_medium=member_android)
- Email: khandelwal.shreyansh.sk@gmail.com

## License

MIT License — see [LICENSE](LICENSE) for details.
