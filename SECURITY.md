# Security Policy

## Supported Versions

Security fixes are provided for the latest released minor version of `cleanforge_cli`.

| Version | Supported          |
| ------- | ------------------ |
| 1.0.x   | :white_check_mark: |
| < 1.0.0 | :x:                |

## Scope

Security vulnerabilities relevant to `cleanforge_cli` include, but are not limited to:

- **Command injection** via subprocess or FVM/Flutter SDK execution (`FlutterSdkManager`, `DartToolRunner`, brick hooks).
- **Path traversal** during project/feature scaffolding or deletion (`cleanforge create`, `cleanforge feature`, `cleanforge remove`).
- **Unsafe configuration merging** in `McpConfigInstaller` (`.mcp.json`, `.cursor/mcp.json`, `.gemini/settings.json`, `.agents/mcp_config.json`).
- **Arbitrary code injection** in generated templates (`bricks/`) or `package:analyzer` AST rewrites (`AstCodeInjector`, `MethodSliceGenerator`).
- **Accidental exposure of secrets**, API keys, or tokens in generated files or logs.

## Reporting a Vulnerability

**Please do not report security vulnerabilities through public GitHub issues or discussions.**

Instead, report them privately using GitHub Private Vulnerability Reporting:

- **Private Security Advisory:** [https://github.com/SHREYANSHSK/cleanforge-cli/security/advisories/new](https://github.com/SHREYANSHSK/cleanforge-cli/security/advisories/new)

Please include:

- A clear description of the vulnerability and its potential impact.
- Exact steps or a minimal proof-of-concept to reproduce the issue.
- The `cleanforge_cli` version, Dart/Flutter version, and OS affected.
- Any suggested fix or mitigation, if you have one.

## Response Timeline

- **Acknowledgment:** Within 48 hours of receiving your report.
- **Triage & Assessment:** Within 7 days, including severity assessment and planned remediation timeline.
- **Disclosure:** Once a fix is released, we will coordinate disclosure and credit the reporter if desired.
