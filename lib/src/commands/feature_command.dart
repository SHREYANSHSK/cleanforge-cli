import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason/mason.dart';
import 'package:path/path.dart' as p;

import '../bundles/cleanforge_feature_bundle.dart';
import '../config/cleanforge_config.dart';
import '../utils/hook_dependency_helper.dart';
import '../utils/validators.dart';

/// {@template feature_command}
/// `cleanforge feature <feature_name>` command that wraps the
/// `cleanforge_feature` Mason brick and reads `cleanforge.yaml` silently.
/// {@endtemplate}
class FeatureCommand extends Command<int> {
  /// {@macro feature_command}
  FeatureCommand({required Logger logger}) : _logger = logger {
    argParser
      ..addOption(
        'name',
        abbr: 'n',
        help: 'Name of the feature (snake_case). Alias for <feature_name>.',
      )
      ..addFlag(
        'lean',
        negatable: true,
        defaultsTo: false,
        help: 'Override lean_domain setting for this feature.',
      )
      ..addFlag(
        'tests',
        negatable: true,
        defaultsTo: true,
        help: 'Generate paired unit tests for the feature.',
      )
      ..addFlag(
        'skip-existing',
        negatable: false,
        help: 'Do not overwrite existing files in the feature directory.',
      )
      ..addFlag(
        'dry-run',
        negatable: false,
        help: 'Preview files and wiring changes without writing to disk.',
      );
  }

  final Logger _logger;

  @override
  String get name => 'feature';

  @override
  String get description =>
      'Scaffold a new Clean Architecture feature with DI and route wiring.';

  @override
  String get invocation => 'cleanforge feature <feature_name> [options]';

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
    final optionName = (results['name'] as String?)?.trim();
    final positionalName =
        results.rest.isNotEmpty ? results.rest.first.trim() : null;
    final featureName = (optionName != null && optionName.isNotEmpty)
        ? optionName
        : positionalName;

    if (featureName == null || featureName.isEmpty) {
      usageException('Missing required argument: <feature_name>.');
    }

    if (!isValidSnakeCase(featureName)) {
      _logger.err(
        'Invalid feature name "$featureName". '
        'Feature names must be snake_case matching ^[a-z][a-z0-9_]*\$.',
      );
      return ExitCode.usage.code;
    }

    CleanforgeConfig config;
    final configFile = File(p.join(projectDir.path, 'cleanforge.yaml'));
    if (configFile.existsSync()) {
      try {
        config = CleanforgeConfig.fromYamlFile(configFile);
      } on CleanforgeConfigException catch (e) {
        _logger.err(e.message);
        return ExitCode.config.code;
      }
    } else {
      _logger.warn(
        'No cleanforge.yaml found in "${projectDir.path}". '
        'Falling back to default GetX settings.',
      );
      config = CleanforgeConfig.legacyDefaults();
    }

    if (results.wasParsed('lean')) {
      config = config.copyWith(leanDomain: results['lean'] as bool);
    }

    final generateTests = results['tests'] as bool;
    final skipExisting = results['skip-existing'] as bool;
    final dryRun = results['dry-run'] as bool;

    if (dryRun) {
      return _runDryRun(
        projectDir: projectDir,
        featureName: featureName,
        config: config,
        generateTests: generateTests,
        skipExisting: skipExisting,
      );
    }

    final conflictResolution = skipExisting
        ? FileConflictResolution.skip
        : FileConflictResolution.overwrite;

    final progress = _logger.progress('Scaffolding feature $featureName...');
    try {
      final generator =
          await MasonGenerator.fromBundle(cleanforgeFeatureBundle);
      await ensureHookDependencies(generator);
      final target = DirectoryGeneratorTarget(projectDir);

      var vars = <String, dynamic>{
        'invoked_via_cli': true,
        ...config.toMasonVars(),
        'feat': featureName,
        'generate_tests': generateTests,
      };

      await generator.hooks.preGen(
        vars: vars,
        workingDirectory: projectDir.path,
        onVarsChanged: (updatedVars) => vars = updatedVars,
      );

      await generator.generate(
        target,
        vars: vars,
        fileConflictResolution: conflictResolution,
        logger: _logger,
      );

      await generator.hooks.postGen(
        vars: vars,
        workingDirectory: projectDir.path,
      );

      progress.complete('Scaffolded feature $featureName');
      return ExitCode.success.code;
    } catch (e, stackTrace) {
      progress.fail('Failed to scaffold feature $featureName');
      _logger.err('$e');
      _logger.detail('$stackTrace');
      return ExitCode.software.code;
    }
  }

  Future<int> _runDryRun({
    required Directory projectDir,
    required String featureName,
    required CleanforgeConfig config,
    required bool generateTests,
    required bool skipExisting,
  }) async {
    final tempDir = Directory.systemTemp.createTempSync('cleanforge_dry_run_');
    final originalCwd = Directory.current;
    try {
      // Copy minimal project metadata so pre_gen and post_gen behave accurately.
      for (final rel in ['pubspec.yaml', 'cleanforge.yaml']) {
        final src = File(p.join(projectDir.path, rel));
        if (src.existsSync()) {
          File(p.join(tempDir.path, rel))
            ..createSync(recursive: true)
            ..writeAsStringSync(src.readAsStringSync());
        }
      }

      final generator =
          await MasonGenerator.fromBundle(cleanforgeFeatureBundle);
      await ensureHookDependencies(generator);

      var vars = <String, dynamic>{
        'invoked_via_cli': true,
        ...config.toMasonVars(),
        'feat': featureName,
        'generate_tests': generateTests,
        'uses_build_runner': false,
      };

      Directory.current = tempDir;
      await generator.hooks.preGen(
        vars: vars,
        workingDirectory: tempDir.path,
        onVarsChanged: (updatedVars) => vars = updatedVars,
      );

      await generator.generate(
        DirectoryGeneratorTarget(tempDir),
        vars: vars,
        fileConflictResolution: FileConflictResolution.overwrite,
        logger: Logger(level: Level.quiet),
      );

      await generator.hooks.postGen(
        vars: vars,
        workingDirectory: tempDir.path,
      );

      _logger.info(
        'Dry run preview for feature "$featureName" (no files written):',
      );
      final generatedFiles = tempDir
          .listSync(recursive: true)
          .whereType<File>()
          .map((f) => p.relative(f.path, from: tempDir.path))
          .where((rel) => rel != 'pubspec.yaml' && rel != 'cleanforge.yaml')
          .toList()
        ..sort();

      for (final rel in generatedFiles) {
        final destFile = File(p.join(projectDir.path, rel));
        final exists = destFile.existsSync();
        final action =
            exists ? (skipExisting ? 'SKIP (exists)' : 'OVERWRITE') : 'CREATE';
        _logger.info('  [$action] $rel');
      }

      _logger.info('Planned wiring updates:');
      for (final rel in [
        p.join('lib', 'routes', 'app_routes.dart'),
        p.join('lib', 'routes', 'app_router.dart'),
        if (config.state == 'cubit' || config.state == 'bloc')
          p.join('lib', 'app', 'di', 'service_locator.dart'),
        p.join(
          'lib',
          'common',
          'resources',
          'network_resources',
          'api_endpoints.dart',
        ),
      ]) {
        if (File(p.join(projectDir.path, rel)).existsSync()) {
          _logger.info('  [UPDATE] $rel');
        }
      }

      return ExitCode.success.code;
    } catch (e, stackTrace) {
      _logger.err('Dry run failed: $e');
      _logger.detail('$stackTrace');
      return ExitCode.software.code;
    } finally {
      Directory.current = originalCwd;
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    }
  }
}
