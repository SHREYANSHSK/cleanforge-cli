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

    final progress = _logger.progress('Scaffolding feature $featureName...');
    try {
      final generator =
          await MasonGenerator.fromBundle(cleanforgeFeatureBundle);
      await ensureHookDependencies(generator);
      final target = DirectoryGeneratorTarget(projectDir);

      var vars = <String, dynamic>{
        ...config.toMasonVars(),
        'feat': featureName,
      };

      await generator.hooks.preGen(
        vars: vars,
        workingDirectory: projectDir.path,
        onVarsChanged: (updatedVars) => vars = updatedVars,
      );

      await generator.generate(
        target,
        vars: vars,
        fileConflictResolution: FileConflictResolution.overwrite,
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
}
