# CleanForge CLI Examples

This directory contains usage examples for **`cleanforge_cli`**.

For a complete, runnable Flutter project scaffolded with CleanForge CLI, check out the reference repository:

👉 **[SHREYANSHSK/CleanForge-example](https://github.com/SHREYANSHSK/CleanForge-example)**

---

## Install

```bash
dart pub global activate cleanforge_cli
```

You can also run the printed workflow script in this folder:

```bash
dart run example/example.dart
```

---

## 1. Create a Project

### Interactive Wizard

```bash
cleanforge create my_app
```

### Preset (Non-Interactive)

```bash
# Production preset: Cubit + GoRouter + Dio + Dart 3 + Result + Strict Domain
cleanforge create my_app --preset production --org com.acme --no-interactive

# Riverpod preset: Riverpod + GoRouter + Dio + Freezed + Result + Strict Domain
cleanforge create my_app --preset riverpod --org com.acme --no-interactive

# Rapid preset: GetX + GoRouter + Dio + Dart 3 + Result + Lean Domain
cleanforge create my_app --preset rapid --org com.acme --no-interactive
```

### Custom Stack

```bash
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

## 2. Generate a Feature Slice

```bash
cd my_app

# Full slice: data, domain, presentation, DI, routing, endpoints, and unit tests
cleanforge feature orders

# Preview without writing files
cleanforge feature payments --dry-run

# Lean feature without unit tests
cleanforge feature profile --lean --no-tests
```

---

## 3. Add a Method Across All Layers (AST Injection)

```bash
# List endpoint
cleanforge method orders getOrders \
  --return "List<OrderEntity>" \
  --params "int page" \
  --endpoint "/orders"

# Path variable endpoint (supports {id}, :id, and $id)
cleanforge method orders getOrderById \
  --return "OrderEntity" \
  --params "String id" \
  --endpoint "/orders/{id}" \
  --http get

# Preview AST edits without writing to disk
cleanforge method orders cancelOrder \
  --return "bool" \
  --params "String orderId, String reason" \
  --endpoint "/orders/{orderId}/cancel" \
  --http post \
  --dry-run
```

---

## 4. Remove a Feature

Removes `lib/features/<feature>/`, `test/features/<feature>/`, and all `// [CLEANFORGE:<feature>:START/END]` blocks from DI, router, and endpoint files.

```bash
cleanforge remove orders
cleanforge remove home --force
```

---

## 5. `cleanforge.yaml` Example

```yaml
org: "com.acme"
flutter_version: "3.50.2"

architecture:
  state: cubit           # cubit | bloc | riverpod | getx
  router: go_router      # go_router | auto_route
  http: dio              # dio | http
  serialization: dart3   # dart3 | freezed | json_serializable
  local_storage: none    # none | shared_preferences | hive_ce
  error_handling: result # result | fpdart
  lean_domain: false

ai:
  generate_rules: true
```

---

## 6. AI Rules & MCP Setup

```bash
# Regenerate CLAUDE.md, GEMINI.md, .cursor/rules/cleanforge.mdc, and SKILL.md
cleanforge sync-rules --force

# Install workspace MCP configs
cleanforge mcp install

# Install global MCP configs for specific clients
cleanforge mcp install --global --client claude --client cursor
```
