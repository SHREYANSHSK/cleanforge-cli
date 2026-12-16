import 'dart:async';

import 'package:args/args.dart';
import 'package:args/command_runner.dart';
import 'package:cli_completion/cli_completion.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:pub_updater/pub_updater.dart';

import 'commands/create_command.dart';
import 'commands/feature_command.dart';
import 'commands/mcp_command.dart';
import 'commands/method_command.dart';
import 'commands/remove_command.dart';
import 'commands/sync_rules_command.dart';
import 'commands/update_command.dart';
import 'version.dart';

/// Executable name for `cleanforge_cli`.
const executableName = 'cleanforge';

/// Package name on pub.dev.
const packageName = 'cleanforge_cli';

/// Description for `cleanforge_cli`.
const packageDescription =
    'A standalone Dart CLI for Clean Architecture Flutter scaffolding.';

/// {@template cleanforge_command_runner}
/// A [CommandRunner] for the `cleanforge` CLI.
/// {@endtemplate}
class CleanforgeCommandRunner extends CompletionCommandRunner<int> {
  /// {@macro cleanforge_command_runner}
  CleanforgeCommandRunner({
    Logger? logger,
    PubUpdater? pubUpdater,
  })  : _logger = logger ?? Logger(),
        _pubUpdater = pubUpdater ?? PubUpdater(),
        super(executableName, packageDescription) {
    argParser
      ..addFlag(
        'version',
        abbr: 'v',
        negatable: false,
        help: 'Print the current version.',
      )
      ..addFlag(
        'verbose',
        negatable: false,
        help: 'Noisy logging, including all shell commands executed.',
      );

    addCommand(CreateCommand(logger: _logger));
    addCommand(FeatureCommand(logger: _logger));
    addCommand(MethodCommand(logger: _logger));
    addCommand(RemoveCommand(logger: _logger));
    addCommand(SyncRulesCommand(logger: _logger));
    addCommand(McpCommand(logger: _logger));
    addCommand(UpdateCommand(logger: _logger, pubUpdater: _pubUpdater));
  }

  final Logger _logger;
  final PubUpdater _pubUpdater;

  @override
  void printUsage() => _logger.info(usage);

  bool _isMcpStdioServer(ArgResults topLevelResults) {
    final topLevelCommand = topLevelResults.command;
    return topLevelCommand?.name == 'mcp' && topLevelCommand?.command == null;
  }

  @override
  Future<int> run(Iterable<String> args) async {
    try {
      final topLevelResults = parse(args);
      if (_isMcpStdioServer(topLevelResults)) {
        _logger.level = Level.quiet;
      } else if (topLevelResults['verbose'] == true) {
        _logger.level = Level.verbose;
      }
      return await runCommand(topLevelResults) ?? ExitCode.success.code;
    } on FormatException catch (e, stackTrace) {
      _logger
        ..err(e.message)
        ..err('$stackTrace')
        ..info('')
        ..info(usage);
      return ExitCode.usage.code;
    } on UsageException catch (e) {
      _logger
        ..err(e.message)
        ..info('')
        ..info(e.usage);
      return ExitCode.usage.code;
    } catch (e, stackTrace) {
      _logger.err('$e');
      _logger.detail('$stackTrace');
      return ExitCode.software.code;
    }
  }

  @override
  Future<int?> runCommand(ArgResults topLevelResults) async {
    // Fast-path completion and mcp stdio server without update check.
    final commandName = topLevelResults.command?.name;
    if (commandName == 'completion' || _isMcpStdioServer(topLevelResults)) {
      return super.runCommand(topLevelResults);
    }

    int? exitCode;
    if (topLevelResults['version'] == true) {
      _logger.info(packageVersion);
      exitCode = ExitCode.success.code;
    } else {
      exitCode = await super.runCommand(topLevelResults);
    }

    // Non-blocking update check on exit.
    if (topLevelResults['version'] != true && commandName != 'update') {
      await _checkForUpdates();
    }

    return exitCode;
  }

  Future<void> _checkForUpdates() async {
    try {
      final latestVersion = await _pubUpdater
          .getLatestVersion(packageName)
          .timeout(const Duration(seconds: 2));
      final isUpToDate = await _pubUpdater
          .isUpToDate(
            packageName: packageName,
            currentVersion: packageVersion,
          )
          .timeout(const Duration(seconds: 2));
      if (!isUpToDate) {
        _logger
          ..info('')
          ..info(
            'Update available! $packageVersion -> $latestVersion\n'
            'Run `cleanforge update` or `dart pub global activate $packageName` to update.',
          );
      }
    } catch (_) {
      // Silently ignore update check errors (e.g., offline or unpublished).
    }
  }
}
