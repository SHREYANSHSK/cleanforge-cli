import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:path/path.dart' as p;

import '../config/cleanforge_config.dart';
import '../utils/validators.dart';
import '../wiring/scoped_wiring.dart';

/// {@template remove_command}
/// `cleanforge remove <feature_name>` command that removes a feature module
/// and strips all feature-scoped DI/route wiring markers.
/// {@endtemplate}
class RemoveCommand extends Command<int> {
  /// {@macro remove_command}
  RemoveCommand({required Logger logger}) : _logger = logger {
    argParser.addFlag(
      'force',
      abbr: 'f',
      negatable: false,
      help: 'Skip confirmation prompt before deleting feature files.',
    );
  }

  final Logger _logger;

  @override
  String get name => 'remove';

  @override
  String get description =>
      'Remove a Clean Architecture feature and strip its scoped DI/route wiring.';

  @override
  String get invocation => 'cleanforge remove <feature_name> [--force]';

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

    final results = argResults!;
    if (results.rest.isEmpty) {
      usageException('Missing required argument: <feature_name>.');
    }

    final featureName = results.rest.first.trim();
    if (!isValidSnakeCase(featureName)) {
      _logger.err(
        'Invalid feature name "$featureName". '
        'Feature names must be snake_case matching ^[a-z][a-z0-9_]*\$.',
      );
      return ExitCode.usage.code;
    }

    final libFeatureDir =
        Directory(p.join(projectDir.path, 'lib', 'features', featureName));
    if (!libFeatureDir.existsSync()) {
      _logger.err(
        'Feature "$featureName" not found at "${libFeatureDir.path}".',
      );
      return ExitCode.usage.code;
    }

    final configFile = File(p.join(projectDir.path, 'cleanforge.yaml'));
    final CleanforgeConfig config;
    if (configFile.existsSync()) {
      try {
        config = CleanforgeConfig.fromYamlFile(configFile);
      } on CleanforgeConfigException catch (e) {
        _logger.err(e.message);
        return ExitCode.config.code;
      }
    } else {
      config = CleanforgeConfig.legacyDefaults();
    }

    final force = results['force'] as bool;
    if (!force) {
      final confirmed = _logger.confirm(
        'Remove feature $featureName and strip its DI/route wiring?',
      );
      if (!confirmed) {
        _logger.info('Cancelled removal of "$featureName".');
        return ExitCode.success.code;
      }
    }

    final progress = _logger.progress('Removing feature $featureName...');
    try {
      final removedDirs = <String>[];
      await libFeatureDir.delete(recursive: true);
      removedDirs.add(p.relative(libFeatureDir.path, from: projectDir.path));

      final testFeatureDir =
          Directory(p.join(projectDir.path, 'test', 'features', featureName));
      if (testFeatureDir.existsSync()) {
        await testFeatureDir.delete(recursive: true);
        removedDirs.add(p.relative(testFeatureDir.path, from: projectDir.path));
      }

      final libDir = Directory(p.join(projectDir.path, 'lib'));
      final modifiedFiles = await ScopedWiring.stripFeatureFromDirectory(
        libDir,
        featureName,
      );

      if (modifiedFiles.isNotEmpty) {
        await _formatModifiedFiles(projectDir, modifiedFiles);
      }

      final hasPackageConfig = File(
        p.join(projectDir.path, '.dart_tool', 'package_config.json'),
      ).existsSync();
      if (config.router == 'auto_route' && hasPackageConfig) {
        try {
          final result = await Process.run(
            'dart',
            ['run', 'build_runner', 'build', '--delete-conflicting-outputs'],
            workingDirectory: projectDir.path,
            runInShell: true,
          );
          if (result.exitCode != 0) {
            progress.fail(
              '⚠️ Feature removed, but generated routes could not be updated. You can try running "dart run build_runner build --delete-conflicting-outputs" manually.',
            );
            _logger.err(
              '⚠️ build_runner exited with code ${result.exitCode}: '
              '${result.stderr}',
            );
            return ExitCode.software.code;
          }
          _logger.info('Updated generated auto_route files.');
        } on ProcessException catch (e) {
          progress.fail(
            '⚠️ Feature removed, but generated routes could not be updated. You can try running "dart run build_runner build --delete-conflicting-outputs" manually.',
          );
          _logger.err('⚠️ Failed to run build_runner: $e');
          return ExitCode.software.code;
        }
      }

      progress.complete('Removed feature $featureName');
      _logger.info(
        'Removed directories: ${removedDirs.join(', ')}',
      );
      if (modifiedFiles.isEmpty) {
        _logger.info('No scoped wiring blocks found for "$featureName".');
      } else {
        final paths = modifiedFiles
            .map((f) => p.relative(f.path, from: projectDir.path))
            .join(', ');
        _logger.info('Stripped scoped registrations from: $paths');
      }
      return ExitCode.success.code;
    } catch (e, stackTrace) {
      progress.fail('Failed to remove feature $featureName');
      _logger.err('$e');
      _logger.detail('$stackTrace');
      return ExitCode.software.code;
    }
  }

  Future<void> _formatModifiedFiles(
    Directory projectDir,
    List<File> modifiedFiles,
  ) async {
    try {
      final relativePaths = modifiedFiles
          .map((f) => p.relative(f.path, from: projectDir.path))
          .toList();
      final result = await Process.run(
        'dart',
        ['format', ...relativePaths],
        workingDirectory: projectDir.path,
        runInShell: true,
      );
      if (result.exitCode != 0) {
        _logger.warn(
          'dart format exited with code ${result.exitCode}: ${result.stderr}',
        );
      }
    } catch (e) {
      _logger.warn('Failed to run dart format on modified files: $e');
    }
  }
}
