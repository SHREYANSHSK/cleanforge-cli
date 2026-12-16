import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';

import '../mcp/mcp_config_installer.dart';
import '../utils/validators.dart';

/// {@template mcp_install_command}
/// `cleanforge mcp install [--global] [--client <name>]` command that writes or
/// merges CleanForge MCP server configurations for supported AI IDEs and CLIs.
/// {@endtemplate}
class McpInstallCommand extends Command<int> {
  /// {@macro mcp_install_command}
  McpInstallCommand({
    required Logger logger,
    McpConfigInstaller? installer,
  })  : _logger = logger,
        _installer = installer {
    argParser
      ..addFlag(
        'global',
        abbr: 'g',
        negatable: false,
        help:
            'Install into global user-level MCP configuration files instead of the current workspace.',
      )
      ..addMultiOption(
        'client',
        abbr: 'c',
        allowed: const <String>[
          'claude',
          'cursor',
          'gemini',
          'antigravity',
          'vscode',
          'all',
        ],
        defaultsTo: const <String>['all'],
        help: 'Target AI client(s) to configure.',
      );
  }

  final Logger _logger;
  final McpConfigInstaller? _installer;

  @override
  String get name => 'install';

  @override
  String get description =>
      'Install CleanForge MCP configuration for AI IDEs and CLIs.';

  @override
  String get invocation =>
      'cleanforge mcp install [--global] [--client <name>]';

  @override
  Future<int> run() async {
    final results = argResults!;
    final isGlobal = results['global'] as bool;
    final rawClients = results['client'] as List<String>;
    final clients = _parseClients(rawClients);

    if (!isGlobal && !isProjectRoot(Directory.current)) {
      _logger.err(
        'Not a valid Dart/Flutter project root. '
        'No pubspec.yaml found in "${Directory.current.path}". '
        'Run inside a project directory or pass --global to configure user-level MCP settings.',
      );
      return ExitCode.usage.code;
    }

    final installer = _installer ?? McpConfigInstaller();

    try {
      final writtenPaths = isGlobal
          ? await installer.installGlobal(clients: clients)
          : await installer.installWorkspace(
              Directory.current,
              clients: clients,
            );

      _logger.success(
        isGlobal
            ? 'Installed global CleanForge MCP configuration:'
            : 'Installed workspace CleanForge MCP configuration:',
      );
      for (final path in writtenPaths) {
        _logger.info('  • $path');
      }
      _logger.info(
        '\nOpen your IDE and click Approve / Enable once if prompted to '
        'activate the CleanForge MCP server.',
      );
      return ExitCode.success.code;
    } on FormatException catch (e) {
      _logger.err(e.message);
      return ExitCode.config.code;
    } on StateError catch (e) {
      _logger.err(e.message);
      return ExitCode.config.code;
    }
  }

  Set<McpClient>? _parseClients(List<String> rawClients) {
    if (rawClients.contains('all')) {
      return null;
    }
    return rawClients.map(McpClient.values.byName).toSet();
  }
}
