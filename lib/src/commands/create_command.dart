import 'dart:io';

import 'package:args/args.dart';
import 'package:args/command_runner.dart';
import 'package:mason/mason.dart';
import 'package:path/path.dart' as p;

import '../ai/ai_rules_generator.dart';
import '../bundles/cleanforge_bundle.dart';
import '../config/cleanforge_config.dart';
import '../mcp/mcp_config_installer.dart';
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
        help:
            'Organization identifier in reverse-domain notation (e.g. com.mycompany).',
        defaultsTo: CleanforgeConfig.defaultOrg,
      )
      ..addOption(
        'description',
        abbr: 'd',
        help: 'A brief description of your project.',
        defaultsTo: 'A new Flutter project using Clean Architecture',
      )
      ..addOption(
        'platforms',
        help: 'Comma-separated target platforms for the Flutter project.',
        defaultsTo: 'ios,android',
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
        'ai-rules',
        negatable: true,
        defaultsTo: true,
        help:
            'Generate AI agent rule files (CLAUDE.md, GEMINI.md, Cursor, Skill).',
      )
      ..addFlag(
        'interactive',
        negatable: true,
        defaultsTo: true,
        help: 'Run interactive setup wizard when --preset is omitted.',
      )
      ..addFlag(
        'yes',
        abbr: 'y',
        negatable: false,
        help: 'Override an existing project folder without prompting.',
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

    var projectName = results.rest.first.trim();
    if (!isValidPackageName(projectName)) {
      _logger.err(
        'Invalid project name "$projectName". '
        'Project names must match ^[a-z][a-z0-9_]*\$ '
        '(lowercase letters, numbers, and underscores, starting with a letter).',
      );
      return ExitCode.usage.code;
    }

    final mode = results['mode'] as String;
    final platforms = _resolvePlatforms(results);
    if (platforms == null) return ExitCode.usage.code;
    if (mode == 'new_project' &&
        results['yes'] != true &&
        Directory(p.join(Directory.current.path, projectName)).existsSync()) {
      if (!_isInteractiveTerminal()) {
        _logger.err(
          'Project folder "$projectName" already exists. '
          'Use --yes to explicitly override it, or run this command in an '
          'interactive terminal to choose another name.',
        );
        return ExitCode.usage.code;
      }
      final resolvedName = await _resolveAvailableProjectName(projectName);
      if (resolvedName == null) return ExitCode.success.code;
      projectName = resolvedName;
    }

    String? orgOverride;
    if (results.wasParsed('org')) {
      orgOverride = (results['org'] as String).trim();
      if (!isValidOrg(orgOverride)) {
        _logger.err(
          'Invalid organization "$orgOverride". '
          'Organization must use reverse-domain notation matching '
          r'^[a-z][a-z0-9_]*(\.[a-z][a-z0-9_]*)+$ (e.g. com.example).',
        );
        return ExitCode.usage.code;
      }
    }

    if (orgOverride == null &&
        results['interactive'] == true &&
        _isInteractiveTerminal()) {
      orgOverride = _promptOrg();
    }

    final packageName = results['package-name'] as String;
    final projectDescription = results['description'] as String;

    final config = _resolveConfig(results, orgOverride: orgOverride);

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
        'invoked_via_cli': true,
        'mode': mode,
        'project_name': projectName,
        'platforms': platforms.join(','),
        'package_name': packageName,
        'org': config.org,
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

      List<String> generatedRuleFiles = const [];
      List<String> generatedMcpFiles = const [];
      if (config.generateRules) {
        generatedRuleFiles = await const AiRulesGenerator().generate(
          projectRoot,
          config,
        );
        generatedMcpFiles = await McpConfigInstaller().installWorkspace(
          projectRoot,
        );
      }

      progress.complete('Created $projectName');
      for (final ruleFile in generatedRuleFiles) {
        _logger.detail('Generated AI agent rule file: $ruleFile');
      }
      for (final mcpFile in generatedMcpFiles) {
        _logger.detail('Generated MCP config file: $mcpFile');
      }
      return ExitCode.success.code;
    } catch (e, stackTrace) {
      progress.fail('Failed to create $projectName');
      _logger.err('$e');
      _logger.detail('$stackTrace');
      return ExitCode.software.code;
    }
  }

  static const _allowedPlatforms = [
    'ios',
    'android',
    'web',
    'macos',
    'windows',
    'linux',
  ];

  List<String>? _resolvePlatforms(ArgResults results) {
    if (results.wasParsed('platforms')) {
      return _parsePlatforms(results['platforms'] as String);
    }

    if (results['interactive'] == true && _isInteractiveTerminal()) {
      final selection = _logger.chooseAny<String>(
        'Choose target platforms (press space to select and enter to confirm):',
        choices: _allowedPlatforms,
        defaultValues: const ['ios', 'android'],
      );
      return _parsePlatforms(selection.join(','));
    }

    return _parsePlatforms(results['platforms'] as String);
  }

  List<String>? _parsePlatforms(String value) {
    final platforms = value
        .split(',')
        .map((platform) => platform.trim().toLowerCase())
        .where((platform) => platform.isNotEmpty)
        .toSet()
        .toList();
    final invalid = platforms
        .where((platform) => !_allowedPlatforms.contains(platform))
        .toList();
    if (platforms.isEmpty || invalid.isNotEmpty) {
      _logger.err(
        'Invalid platforms "$value". Choose one or more of: '
        '${_allowedPlatforms.join(', ')}.',
      );
      return null;
    }
    return platforms;
  }

  Future<String?> _resolveAvailableProjectName(String projectName) async {
    while (
        Directory(p.join(Directory.current.path, projectName)).existsSync()) {
      final action = _logger.chooseOne<String>(
        'Project folder "$projectName" already exists. What would you like to do?',
        choices: const [
          'continue and override',
          'change project name',
          'cancel',
        ],
        defaultValue: 'change project name',
      );
      if (action == 'cancel') return null;
      if (action == 'continue and override') return projectName;

      while (true) {
        final newName =
            _logger.prompt('Enter a different project name:').trim();
        if (!isValidPackageName(newName)) {
          _logger.err(
            'Invalid project name "$newName". Use lowercase letters, '
            'numbers, and underscores, starting with a letter.',
          );
          continue;
        }
        projectName = newName;
        break;
      }
    }
    return projectName;
  }

  CleanforgeConfig _resolveConfig(
    ArgResults results, {
    String? orgOverride,
  }) {
    final preset = results['preset'] as String?;
    final flutterVersionOpt = results['flutter-version'] as String?;
    final interactiveFlag = results['interactive'] as bool;

    CleanforgeConfig config;
    if (preset != null) {
      config = CleanforgeConfig.fromPreset(
        preset,
        org: orgOverride ?? CleanforgeConfig.defaultOrg,
        flutterVersion:
            flutterVersionOpt ?? FlutterSdkManager.defaultFlutterVersion,
      );
    } else if (interactiveFlag && _isInteractiveTerminal()) {
      config = _runInteractiveWizard(
        orgOverride: orgOverride,
        flutterVersionOverride: flutterVersionOpt,
      );
    } else {
      config = CleanforgeConfig.fromPreset(
        'production',
        org: orgOverride ?? CleanforgeConfig.defaultOrg,
        flutterVersion:
            flutterVersionOpt ?? FlutterSdkManager.defaultFlutterVersion,
      );
    }

    final stateOverride = (results['state'] as String?) ??
        (results.wasParsed('state-management')
            ? results['state-management'] as String?
            : null);

    return config.copyWith(
      org: orgOverride,
      flutterVersion: flutterVersionOpt,
      state: stateOverride,
      router: results['router'] as String?,
      http: results['http'] as String?,
      serialization: results['serialization'] as String?,
      localStorage: results['local-storage'] as String?,
      errorHandling: results['error-handling'] as String?,
      leanDomain: results.wasParsed('lean') ? results['lean'] as bool : null,
      generateRules:
          results.wasParsed('ai-rules') ? results['ai-rules'] as bool : null,
    );
  }

  String _promptOrg() {
    while (true) {
      final input = _logger
          .prompt(
            'Organization (e.g. com.example):',
            defaultValue: CleanforgeConfig.defaultOrg,
          )
          .trim();
      if (isValidOrg(input)) {
        return input;
      }
      _logger.err(
        'Invalid organization "$input". '
        'Use reverse-domain notation (e.g. com.example).',
      );
    }
  }

  CleanforgeConfig _runInteractiveWizard({
    String? orgOverride,
    String? flutterVersionOverride,
  }) {
    final org = orgOverride ?? _promptOrg();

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
      'Use lean domain layer without UseCase classes? (Default: No)',
      defaultValue: false,
    );

    return CleanforgeConfig(
      org: org,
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
}
