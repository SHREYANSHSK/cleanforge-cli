import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason/mason.dart';

import '../bundles/cleanforge_bundle.dart';
import '../utils/validators.dart';

/// {@template create_command}
/// `cleanforge create <project_name>` command that wraps the `cleanforge`
/// Mason brick.
/// {@endtemplate}
class CreateCommand extends Command<int> {
  /// {@macro create_command}
  CreateCommand({required Logger logger}) : _logger = logger {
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
        abbr: 'p',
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
        'state-management',
        abbr: 's',
        help: 'Choose state management.',
        allowed: const ['getx'],
        defaultsTo: 'getx',
      )
      ..addOption(
        'on-conflict',
        help: 'File conflict resolution strategy.',
        allowed: const ['overwrite', 'skip', 'prompt', 'append'],
        defaultsTo: 'overwrite',
      );
  }

  final Logger _logger;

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
    final stateManagement = results['state-management'] as String;

    final progress = _logger.progress('Creating $projectName...');
    final conflictResolution = switch (results['on-conflict'] as String) {
      'skip' => FileConflictResolution.skip,
      'prompt' => FileConflictResolution.prompt,
      'append' => FileConflictResolution.append,
      _ => FileConflictResolution.overwrite,
    };
    try {
      final generator = await MasonGenerator.fromBundle(cleanforgeBundle);
      final targetDir = Directory.current;

      var vars = <String, dynamic>{
        'mode': mode,
        'project_name': projectName,
        'package_name': packageName,
        'org': org,
        'description': projectDescription,
        'state_management': stateManagement,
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

      progress.complete('Created $projectName');
      return ExitCode.success.code;
    } catch (e, stackTrace) {
      progress.fail('Failed to create $projectName');
      _logger.err('$e');
      _logger.detail('$stackTrace');
      return ExitCode.software.code;
    }
  }
}
