import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

/// Supported AI IDEs and CLI clients for CleanForge MCP configuration.
enum McpClient {
  /// Claude Code (`.mcp.json` / `~/.claude.json`).
  claude,

  /// Cursor IDE (`.cursor/mcp.json` / `~/.cursor/mcp.json`).
  cursor,

  /// Gemini CLI (`.gemini/settings.json` / `~/.gemini/settings.json`).
  gemini,

  /// Antigravity (`.agents/mcp_config.json` / `~/.gemini/config/mcp_config.json`).
  antigravity,

  /// VS Code / GitHub Copilot (`.vscode/mcp.json` / `~/.copilot/mcp-config.json`).
  vscode,
}

/// Cross-platform MCP configuration installer and non-destructive JSON merger.
class McpConfigInstaller {
  /// Creates an [McpConfigInstaller].
  ///
  /// Optional [homeDirectory], [isWindows], [resolvedExecutable], and
  /// [environment] parameters allow deterministic testing across platforms.
  McpConfigInstaller({
    this.homeDirectory,
    bool? isWindows,
    String? resolvedExecutable,
    Map<String, String>? environment,
  })  : _isWindows = isWindows ?? Platform.isWindows,
        _resolvedExecutable = resolvedExecutable ?? Platform.resolvedExecutable,
        _environment = environment ?? Platform.environment;

  /// Optional override for the user home directory.
  final String? homeDirectory;

  final bool _isWindows;
  final String _resolvedExecutable;
  final Map<String, String> _environment;

  static const JsonEncoder _encoder = JsonEncoder.withIndent('  ');

  /// Standard workspace MCP configuration paths written by default.
  static const List<String> workspaceConfigRelativePaths = <String>[
    '.mcp.json',
    '.cursor/mcp.json',
    '.gemini/settings.json',
    '.agents/mcp_config.json',
  ];

  /// Resolves the MCP server entry for `cleanforge mcp` on the current platform.
  ///
  /// When [isVscode] is `true` (for `.vscode/mcp.json`), includes
  /// `'type': 'stdio'`.
  Map<String, dynamic> resolveServerEntry({bool isVscode = false}) {
    final pathContext = _isWindows ? p.windows : p.posix;
    final exeName = pathContext.basename(_resolvedExecutable).toLowerCase();

    final Map<String, dynamic> entry;
    if (exeName == 'cleanforge' || exeName == 'cleanforge.exe') {
      entry = <String, dynamic>{
        'command': _resolvedExecutable,
        'args': <String>['mcp'],
      };
    } else if (_isWindows) {
      entry = <String, dynamic>{
        'command': 'cmd',
        'args': <String>['/c', 'cleanforge', 'mcp'],
      };
    } else {
      entry = <String, dynamic>{
        'command': _resolvePosixCommand(),
        'args': <String>['mcp'],
      };
    }

    if (isVscode) {
      entry['type'] = 'stdio';
    }
    return entry;
  }

  String _resolvePosixCommand() {
    final pathEnv = _environment['PATH'];
    if (pathEnv != null && pathEnv.isNotEmpty) {
      for (final dir in pathEnv.split(':')) {
        if (dir.isEmpty) continue;
        final candidate = p.posix.join(dir, 'cleanforge');
        if (File(candidate).existsSync()) {
          return candidate;
        }
      }
    }

    final home = homeDirectory ?? _environment['HOME'];
    if (home != null && home.isNotEmpty) {
      final pubCacheCandidate = p.posix.join(
        home,
        '.pub-cache',
        'bin',
        'cleanforge',
      );
      if (File(pubCacheCandidate).existsSync()) {
        return pubCacheCandidate;
      }
    }

    return 'cleanforge';
  }

  /// Installs or merges workspace-level MCP configurations into [projectDir].
  ///
  /// When [clients] is omitted, writes the 4 standard `mcpServers` files
  /// (`.mcp.json`, `.cursor/mcp.json`, `.gemini/settings.json`, and
  /// `.agents/mcp_config.json`). When [McpClient.vscode] is explicitly included,
  /// also writes `.vscode/mcp.json` using the `'servers'` root key.
  ///
  /// Returns the relative paths of all written/updated files.
  Future<List<String>> installWorkspace(
    Directory projectDir, {
    Set<McpClient>? clients,
  }) async {
    final targetClients = clients ??
        const <McpClient>{
          McpClient.claude,
          McpClient.cursor,
          McpClient.gemini,
          McpClient.antigravity,
        };

    final written = <String>[];
    for (final client in targetClients) {
      final _TargetSpec spec = switch (client) {
        McpClient.claude => const _TargetSpec(
            relativePath: '.mcp.json',
            rootKey: 'mcpServers',
          ),
        McpClient.cursor => const _TargetSpec(
            relativePath: '.cursor/mcp.json',
            rootKey: 'mcpServers',
          ),
        McpClient.gemini => const _TargetSpec(
            relativePath: '.gemini/settings.json',
            rootKey: 'mcpServers',
          ),
        McpClient.antigravity => const _TargetSpec(
            relativePath: '.agents/mcp_config.json',
            rootKey: 'mcpServers',
          ),
        McpClient.vscode => const _TargetSpec(
            relativePath: '.vscode/mcp.json',
            rootKey: 'servers',
            isVscode: true,
          ),
      };

      final file = File(p.join(projectDir.path, spec.relativePath));
      await _upsertConfigFile(
        file,
        rootKey: spec.rootKey,
        serverEntry: resolveServerEntry(isVscode: spec.isVscode),
      );
      written.add(spec.relativePath);
    }

    return written;
  }

  /// Installs or merges global user-level MCP configurations.
  ///
  /// When [clients] is omitted, configures all 5 supported clients.
  /// Returns the absolute paths of all written/updated files.
  Future<List<String>> installGlobal({Set<McpClient>? clients}) async {
    final home = _resolveHomeDirectory();
    final targetClients = clients ?? McpClient.values.toSet();
    final pathContext = _isWindows ? p.windows : p.posix;

    final written = <String>[];
    for (final client in targetClients) {
      final String targetPath = switch (client) {
        McpClient.claude => pathContext.join(home, '.claude.json'),
        McpClient.cursor => pathContext.join(home, '.cursor', 'mcp.json'),
        McpClient.gemini => pathContext.join(home, '.gemini', 'settings.json'),
        McpClient.antigravity => pathContext.join(
            home,
            '.gemini',
            'config',
            'mcp_config.json',
          ),
        McpClient.vscode => pathContext.join(
            home,
            '.copilot',
            'mcp-config.json',
          ),
      };

      final file = File(targetPath);
      await _upsertConfigFile(
        file,
        rootKey: 'mcpServers',
        serverEntry: resolveServerEntry(),
      );
      written.add(file.path);
    }

    return written;
  }

  String _resolveHomeDirectory() {
    final home =
        homeDirectory ?? _environment['HOME'] ?? _environment['USERPROFILE'];
    if (home == null || home.trim().isEmpty) {
      throw StateError(
        'Could not determine user home directory from HOME or USERPROFILE.',
      );
    }
    return home;
  }

  Future<void> _upsertConfigFile(
    File file, {
    required String rootKey,
    required Map<String, dynamic> serverEntry,
  }) async {
    final Map<String, dynamic> root;
    if (file.existsSync()) {
      final raw = await file.readAsString();
      final Object? decoded;
      try {
        decoded = jsonDecode(raw);
      } on FormatException catch (e) {
        throw FormatException(
          'Invalid JSON in ${file.path}: ${e.message}',
          e.source,
          e.offset,
        );
      }

      if (decoded is! Map) {
        throw FormatException(
          'Invalid JSON in ${file.path}: expected a JSON object at root.',
        );
      }
      root = Map<String, dynamic>.from(decoded);
    } else {
      root = <String, dynamic>{};
    }

    final existingServers = root[rootKey];
    final Map<String, dynamic> servers;
    if (existingServers == null) {
      servers = <String, dynamic>{};
    } else if (existingServers is Map) {
      servers = Map<String, dynamic>.from(existingServers);
    } else {
      throw FormatException(
        'Invalid JSON in ${file.path}: "$rootKey" must be a JSON object.',
      );
    }

    servers['cleanforge'] = serverEntry;
    root[rootKey] = servers;

    if (!file.parent.existsSync()) {
      await file.parent.create(recursive: true);
    }
    await file.writeAsString('${_encoder.convert(root)}\n');
  }
}

class _TargetSpec {
  const _TargetSpec({
    required this.relativePath,
    required this.rootKey,
    this.isVscode = false,
  });

  final String relativePath;
  final String rootKey;
  final bool isVscode;
}
