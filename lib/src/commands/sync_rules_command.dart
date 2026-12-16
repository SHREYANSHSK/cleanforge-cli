import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:path/path.dart' as p;

import '../ai/ai_rules_generator.dart';
import '../config/cleanforge_config.dart';
import '../mcp/mcp_config_installer.dart';
import '../utils/validators.dart';

/// {@template sync_rules_command}
/// `cleanforge sync-rules [--force]` command that generates or refreshes
/// AI coding agent rule files and workspace MCP configs from `cleanforge.yaml`.
/// {@endtemplate}
class SyncRulesCommand extends Command<int> {
  /// {@macro sync_rules_command}
  SyncRulesCommand({required Logger logger}) : _logger = logger {
    argParser.addFlag(
      'force',
      abbr: 'f',
      negatable: false,
      help: 'Overwrite existing AI agent rule files without prompting.',
    );
  }

  final Logger _logger;

  @override
  String get name => 'sync-rules';

  @override
  String get description =>
      'Generate or refresh AI agent rule files and workspace MCP configs from cleanforge.yaml.';

  @override
  String get invocation => 'cleanforge sync-rules [--force]';

  @override
  Future<int> run() async {
    final projectDir = Directory.current;
    if (!isProjectRoot(projectDir)) {
      _logger.err(
        'Not a valid Dart/Flutter project root. '
        'No pubspec.yaml found in "${projectDir.path}".',
      );
      return ExitCode.usage.code;
    }

    final configFile = File(p.join(projectDir.path, 'cleanforge.yaml'));
    if (!configFile.existsSync()) {
      _logger.err(
        'Missing cleanforge.yaml in "${projectDir.path}". '
        'Run `cleanforge create` to initialize CleanForge configuration.',
      );
      return ExitCode.config.code;
    }

    final CleanforgeConfig config;
    try {
      config = CleanforgeConfig.fromYamlFile(configFile);
    } on CleanforgeConfigException catch (e) {
      _logger.err(e.message);
      return ExitCode.config.code;
    }

    final force = argResults!['force'] as bool;
    final hasExisting = AiRulesGenerator.ruleFileRelativePaths.any(
      (relPath) => File(p.join(projectDir.path, relPath)).existsSync(),
    );

    if (hasExisting && !force) {
      final confirmed = _logger.confirm(
        'Overwrite existing AI agent rule files?',
        defaultValue: true,
      );
      if (!confirmed) {
        _logger.info('Cancelled AI rule sync.');
        return ExitCode.success.code;
      }
    }

    final writtenPaths = await const AiRulesGenerator().generate(
      projectDir,
      config,
    );

    final List<String> mcpConfigPaths;
    try {
      mcpConfigPaths = await McpConfigInstaller().installWorkspace(projectDir);
    } on FormatException catch (e) {
      _logger.err(e.message);
      return ExitCode.config.code;
    }

    _logger.success('Synced AI agent rule files:');
    for (final relPath in writtenPaths) {
      _logger.info('  • $relPath');
    }
    _logger.success('Synced workspace MCP configuration:');
    for (final relPath in mcpConfigPaths) {
      _logger.info('  • $relPath');
    }

    return ExitCode.success.code;
  }
}
