import 'dart:io';

import 'package:args/args.dart';
import 'package:args/command_runner.dart';
import 'package:mason/mason.dart';
import 'package:path/path.dart' as p;

import '../bundles/cleanforge_bundle.dart';
import '../config/cleanforge_config.dart';
import '../utils/flutter_sdk_manager.dart';
import '../utils/hook_dependency_helper.dart';
import '../utils/validators.dart';

/// {@template create_command}
/// `cleanforge create <project_name>` command that wraps the `cleanforge`
/// Mason brick, supporting presets, an interactive architecture wizard,
/// Flutter SDK pinning, and `cleanforge.yaml` persistence.
/// {@endtemplate}
class CreateCommand extends Command<int> {
  /// {@macro create_command}
  CreateCommand({
    required Logger logger,
    bool Function()? isInteractiveTerminal,
    Future<bool> Function()? fvmChecker,
  })  : _logger = logger,
        _isInteractiveTerminal =
            isInteractiveTerminal ?? (() => stdin.hasTerminal),
        _fvmChecker = fvmChecker {
    argParser
      ..addOption(
        'mode',
        abbr: 'm',
        help: 'Choose operation mode.',
        allowed: const ['new_project', 'existing_project'],
        defaultsTo: 'new_project',
      )
      ..addOption(
        'package-name',
        help: 'Package name for imports (auto-detected if omitted).',
        defaultsTo: '',
      )
      ..addOption(
        'org',
        abbr: 'o',
        help: 'Organization name (e.g., com.example).',
        defaultsTo: 'com.example',
      )
      ..addOption(
        'description',
        abbr: 'd',
        help: 'A brief description of your project.',
        defaultsTo: 'A new Flutter project using Clean Architecture',
      )
      ..addOption(
        'preset',
        abbr: 'p',
        help: 'Architecture preset shortcut.',
        allowed: CleanforgeConfig.allowedPresets,
      )
      ..addOption(
        'flutter-version',
        help: 'Pin Flutter SDK version or use system Flutter.',
        allowed: CleanforgeConfig.allowedFlutterVersions,
      )
      ..addOption(
        'state',
        help: 'State management library.',
        allowed: CleanforgeConfig.allowedStates,
      )
      ..addOption(
        'state-management',
        abbr: 's',
        help: 'Alias for --state.',
        allowed: CleanforgeConfig.allowedStates,
      )
      ..addOption(
        'router',
        help: 'Routing library.',
        allowed: CleanforgeConfig.allowedRouters,
      )
      ..addOption(
        'http',
        help: 'HTTP client library.',
        allowed: CleanforgeConfig.allowedHttps,
      )
      ..addOption(
        'serialization',
        help: 'Data model serialization strategy.',
        allowed: CleanforgeConfig.allowedSerializations,
      )
      ..addOption(
        'local-storage',
        help: 'Local storage backend.',
        allowed: CleanforgeConfig.allowedLocalStorages,
      )
      ..addOption(
        'error-handling',
        help: 'Error handling strategy.',
        allowed: CleanforgeConfig.allowedErrorHandlings,
      )
      ..addFlag(
        'lean',
        negatable: true,
        defaultsTo: false,
        help: 'Use lean domain layer without UseCase classes.',
      )
      ..addFlag(
        'interactive',
        negatable: true,
        defaultsTo: true,
        help: 'Run interactive setup wizard when --preset is omitted.',
      )
      ..addOption(
        'on-conflict',
        help: 'File conflict resolution strategy.',
        allowed: const ['overwrite', 'skip', 'prompt', 'append'],
        defaultsTo: 'overwrite',
      );
  }

  final Logger _logger;
  final bool Function() _isInteractiveTerminal;
  final Future<bool> Function()? _fvmChecker;

  @override
  String get name => 'create';

  @override
  String get description => 'Create a new Clean Architecture Flutter project.';

  @override
  String get invocation => 'cleanforge create <project_name> [options]';

  @override
  Future<int> run() async {
    final results = argResults!;
    if (results.rest.isEmpty) {
      usageException('Missing required argument: <project_name>.');
    }

    final projectName = results.rest.first.trim();
    if (!isValidPackageName(projectName)) {
      _logger.err(
        'Invalid project name "$projectName". '
        'Project names must match ^[a-z][a-z0-9_]*\$ '
        '(lowercase letters, numbers, and underscores, starting with a letter).',
      );
      return ExitCode.usage.code;
    }

    final mode = results['mode'] as String;
    final packageName = results['package-name'] as String;
    final org = results['org'] as String;
    final projectDescription = results['description'] as String;

    var config = _resolveConfig(results);
    _warnOnSuboptimalStack(config);

    await FlutterSdkManager.resolveExecutionMode(
      config.flutterVersion,
      logger: _logger,
      fvmChecker: _fvmChecker,
    );

    final progress = _logger.progress('Creating $projectName...');
    final conflictResolution = switch (results['on-conflict'] as String) {
      'skip' => FileConflictResolution.skip,
      'prompt' => FileConflictResolution.prompt,
      'append' => FileConflictResolution.append,
      _ => FileConflictResolution.overwrite,
    };

    try {
      final generator = await MasonGenerator.fromBundle(cleanforgeBundle);
      await ensureHookDependencies(generator);
      final targetDir = Directory.current;

      var vars = <String, dynamic>{
        'mode': mode,
        'project_name': projectName,
        'package_name': packageName,
        'org': org,
        'description': projectDescription,
        ...config.toMasonVars(),
      };

      await generator.hooks.preGen(
        vars: vars,
        workingDirectory: targetDir.path,
        onVarsChanged: (updatedVars) => vars = updatedVars,
      );

      await generator.generate(
        DirectoryGeneratorTarget(targetDir),
        vars: vars,
        logger: _logger,
        fileConflictResolution: conflictResolution,
      );

      await generator.hooks.postGen(
        vars: vars,
        workingDirectory: targetDir.path,
      );

      final projectRoot = mode == 'new_project'
          ? Directory(p.join(targetDir.path, projectName))
          : targetDir;
      await FlutterSdkManager.writeFvmrc(projectRoot, config.flutterVersion);

      final yamlFile = File(p.join(projectRoot.path, 'cleanforge.yaml'));
      if (!yamlFile.existsSync()) {
        await yamlFile.writeAsString(config.toYamlString());
      }

      progress.complete('Created $projectName');
      return ExitCode.success.code;
    } catch (e, stackTrace) {
      progress.fail('Failed to create $projectName');
      _logger.err('$e');
      _logger.detail('$stackTrace');
      return ExitCode.software.code;
    }
  }

  CleanforgeConfig _resolveConfig(ArgResults results) {
    final preset = results['preset'] as String?;
    final flutterVersionOpt = results['flutter-version'] as String?;
    final interactiveFlag = results['interactive'] as bool;

    CleanforgeConfig config;
    if (preset != null) {
      config = CleanforgeConfig.fromPreset(
        preset,
        flutterVersion:
            flutterVersionOpt ?? FlutterSdkManager.defaultFlutterVersion,
      );
    } else if (interactiveFlag && _isInteractiveTerminal()) {
      config = _runInteractiveWizard(
        flutterVersionOverride: flutterVersionOpt,
      );
    } else {
      config = CleanforgeConfig.fromPreset(
        'production',
        flutterVersion:
            flutterVersionOpt ?? FlutterSdkManager.defaultFlutterVersion,
      );
    }

    final stateOverride = (results['state'] as String?) ??
        (results.wasParsed('state-management')
            ? results['state-management'] as String?
            : null);

    return config.copyWith(
      flutterVersion: flutterVersionOpt,
      state: stateOverride,
      router: results['router'] as String?,
      http: results['http'] as String?,
      serialization: results['serialization'] as String?,
      localStorage: results['local-storage'] as String?,
      errorHandling: results['error-handling'] as String?,
      leanDomain:
          results.wasParsed('lean') ? results['lean'] as bool : null,
    );
  }

  CleanforgeConfig _runInteractiveWizard({String? flutterVersionOverride}) {
    final flutterVersion = flutterVersionOverride ??
        _logger.chooseOne<String>(
          'Flutter SDK version:',
          choices: FlutterSdkManager.supportedVersions,
          defaultValue: FlutterSdkManager.defaultFlutterVersion,
        );

    final state = _logger.chooseOne<String>(
      'State management:',
      choices: CleanforgeConfig.allowedStates,
      defaultValue: 'cubit',
    );

    final router = _logger.chooseOne<String>(
      'Routing:',
      choices: CleanforgeConfig.allowedRouters,
      defaultValue: 'go_router',
    );

    final http = _logger.chooseOne<String>(
      'HTTP client:',
      choices: CleanforgeConfig.allowedHttps,
      defaultValue: 'dio',
    );

    final serialization = _logger.chooseOne<String>(
      'Serialization:',
      choices: CleanforgeConfig.allowedSerializations,
      defaultValue: 'dart3',
    );

    final localStorage = _logger.chooseOne<String>(
      'Local storage:',
      choices: CleanforgeConfig.allowedLocalStorages,
      defaultValue: 'none',
    );

    final errorHandling = _logger.chooseOne<String>(
      'Error handling:',
      choices: CleanforgeConfig.allowedErrorHandlings,
      defaultValue: 'result',
    );

    final leanDomain = _logger.confirm(
      'Use lean domain layer without UseCase classes?',
      defaultValue: false,
    );

    return CleanforgeConfig(
      flutterVersion: flutterVersion,
      state: state,
      router: router,
      http: http,
      serialization: serialization,
      localStorage: localStorage,
      errorHandling: errorHandling,
      leanDomain: leanDomain,
    );
  }

  void _warnOnSuboptimalStack(CleanforgeConfig config) {
    if (config.router == 'get_router' &&
        (config.state == 'cubit' ||
            config.state == 'bloc' ||
            config.state == 'riverpod')) {
      _logger.warn(
        'Stack compatibility warning: pairing "get_router" with '
        '"${config.state}" pulls in the full "get" package. '
        'Consider using "go_router" or "auto_route" instead.',
      );
    }
  }
}
