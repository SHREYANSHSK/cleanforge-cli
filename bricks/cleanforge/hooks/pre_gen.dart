import 'dart:convert';
import 'dart:io';
import 'package:mason/mason.dart';

const _flutterToDartSdk = <String, String>{
  '3.50.2': '^3.14.0',
  '3.47.9': '^3.13.0',
  '3.44.9': '^3.12.0',
  'system': '^3.12.0',
};

Future<void> run(HookContext context) async {
  final mode = (context.vars['mode'] as String?)?.trim() ?? 'new_project';
  final projectName = (context.vars['project_name'] as String?)?.trim() ?? '';
  final platforms =
      (context.vars['platforms'] as String?)?.trim() ?? 'ios,android';
  final stateManagement = (context.vars['state'] as String?)?.trim() ??
      (context.vars['state_management'] as String?)?.trim() ??
      'cubit';
  final flutterVersion =
      (context.vars['flutter_version'] as String?)?.trim() ?? '3.50.2';
  final router = (context.vars['router'] as String?)?.trim() ?? 'go_router';
  final http = (context.vars['http'] as String?)?.trim() ?? 'dio';
  final serialization =
      (context.vars['serialization'] as String?)?.trim() ?? 'dart3';
  final localStorage =
      (context.vars['local_storage'] as String?)?.trim() ?? 'none';
  final errorHandling =
      (context.vars['error_handling'] as String?)?.trim() ?? 'result';
  final leanDomain = context.vars['lean_domain'] as bool? ?? false;
  final generateRules = context.vars['generate_rules'] as bool? ?? true;

  context.vars['flutter_version'] = flutterVersion;
  context.vars['dart_sdk_constraint'] =
      (context.vars['dart_sdk_constraint'] as String?)?.trim() ??
          _flutterToDartSdk[flutterVersion] ??
          '^3.12.0';
  context.vars['state'] = stateManagement;
  context.vars['state_management'] = stateManagement;
  context.vars['router'] = router;
  context.vars['http'] = http;
  context.vars['serialization'] = serialization;
  context.vars['local_storage'] = localStorage;
  context.vars['error_handling'] = errorHandling;
  context.vars['lean_domain'] = leanDomain;
  context.vars['generate_rules'] = generateRules;

  // Ensure derived template booleans are always populated.
  context.vars['is_getx'] = stateManagement == 'getx';
  context.vars['is_cubit'] = stateManagement == 'cubit';
  context.vars['is_bloc'] = stateManagement == 'bloc';
  context.vars['is_riverpod'] = stateManagement == 'riverpod';
  context.vars['is_bloc_family'] =
      stateManagement == 'cubit' || stateManagement == 'bloc';
  context.vars['is_go_router'] = router == 'go_router';
  context.vars['is_auto_route'] = router == 'auto_route';
  context.vars['is_dio'] = http == 'dio';
  context.vars['is_http'] = http == 'http';
  context.vars['is_dart3_serialization'] = serialization == 'dart3';
  context.vars['is_freezed'] = serialization == 'freezed';
  context.vars['is_json_serializable'] = serialization == 'json_serializable';
  context.vars['uses_build_runner'] = serialization == 'freezed' ||
      serialization == 'json_serializable' ||
      router == 'auto_route' ||
      stateManagement == 'riverpod';
  context.vars['has_local_storage'] = localStorage != 'none';
  context.vars['is_shared_preferences'] = localStorage == 'shared_preferences';
  context.vars['is_hive_ce'] = localStorage == 'hive_ce';
  context.vars['is_result_error'] = errorHandling == 'result';
  context.vars['is_fpdart'] = errorHandling == 'fpdart';
  context.vars['has_domain_usecases'] = !leanDomain;

  context.logger.info(
      '🔧 Mode: ${mode == "new_project" ? "Creating New Project" : "Using Existing Project"}');
  context.logger
      .info('🧠 State Management: $stateManagement | Router: $router');

  if (mode == 'new_project') {
    await _handleNewProject(
      context,
      projectName,
      stateManagement,
      flutterVersion,
      platforms,
    );
    context.vars['package_name'] = projectName;
  } else {
    final packageName = await _handleExistingProject(
      context,
      projectName,
      stateManagement,
      flutterVersion,
    );
    context.vars['project_name'] = '.';
    context.vars['package_name'] = packageName;
  }
}

Future<bool> _canUseFvmForVersion(String flutterVersion) async {
  if (flutterVersion == 'system') return false;
  try {
    final fvmCheck = await Process.run('fvm', ['--version'], runInShell: true);
    if (fvmCheck.exitCode != 0) return false;

    final home = Platform.environment['FVM_CACHE_PATH'] ??
        (() {
          final userHome = Platform.environment['USERPROFILE'] ??
              Platform.environment['HOME'];
          return userHome == null ? null : '$userHome/fvm/versions';
        })();
    if (home == null) return false;
    return Directory('$home/$flutterVersion').existsSync();
  } catch (_) {
    return false;
  }
}

Future<void> _handleNewProject(
  HookContext context,
  String projectName,
  String stateManagement,
  String flutterVersion,
  String platforms,
) async {
  final org = context.vars['org'] as String? ?? 'com.example';
  final description = context.vars['description'] as String? ??
      'A new Flutter project using Clean Architecture';
  if (projectName.isEmpty) {
    context.logger.err(
      '❌ Error: project_name is required when creating a new project.',
    );
    exit(1);
  }

  final isValidName = RegExp(r'^[a-z][a-z0-9_]*$').hasMatch(projectName);
  if (!isValidName) {
    context.logger.err(
      '❌ Invalid project name: "$projectName". '
      'Use lowercase letters, numbers, and underscores, starting with a letter.',
    );
    exit(1);
  }

  context.logger.info('📦 Project Name: $projectName');

  final projectDir = Directory(projectName);

  if (!await projectDir.exists()) {
    context.logger.info('🚀 Creating new Flutter project "$projectName"...');
    final useFvm = await _canUseFvmForVersion(flutterVersion);
    final executable = useFvm ? 'fvm' : 'flutter';
    final createArgs = <String>[
      if (useFvm) 'flutter',
      'create',
      projectName,
      '--org',
      org,
      '--description',
      description,
      '--platforms',
      platforms,
    ];

    try {
      final result = await Process.start(
        executable,
        createArgs,
        runInShell: true,
      );

      await stdout.addStream(result.stdout);
      await stderr.addStream(result.stderr);

      final exitCode = await result.exitCode;
      if (exitCode != 0) {
        if (exitCode == 69) {
          context.logger.warn(
              'flutter create hit a pub/network error (exit 69). Retrying with --no-pub...');
          final offlineResult = await Process.run(
            executable,
            [...createArgs, '--no-pub'],
            runInShell: true,
          );
          if (offlineResult.exitCode != 0) {
            context.logger.err(
                '❌ Flutter project creation failed with exit code ${offlineResult.exitCode}.');
            exit(1);
          }
          context.vars['pub_offline'] = true;
        } else {
          context.logger.err(
              '❌ Flutter project creation failed with exit code $exitCode.');
          exit(1);
        }
      }

      context.logger
          .success('✅ Flutter project "$projectName" created successfully.');
    } catch (e) {
      context.logger.err('❌ Error creating Flutter project: $e');
      exit(1);
    }
  } else {
    context.logger
        .warn('Folder "$projectName" already exists. Skipping flutter create.');
  }

  await _createConfig(context, projectName, stateManagement, flutterVersion);
}

Future<String> _handleExistingProject(
  HookContext context,
  String projectName,
  String stateManagement,
  String flutterVersion,
) async {
  final targetDir =
      projectName.isEmpty ? Directory.current : Directory(projectName);

  final pubspecFile = File('${targetDir.path}/pubspec.yaml');
  if (!await pubspecFile.exists()) {
    context.logger.err(
      '❌ Error: Not a valid Flutter project! Expected pubspec.yaml in ${targetDir.path}',
    );
    exit(1);
  }

  var packageName = 'my_app';
  try {
    final pubspecContent = await pubspecFile.readAsString();
    final nameMatch =
        RegExp(r'^name:\s*(.+)$', multiLine: true).firstMatch(pubspecContent);
    if (nameMatch != null) {
      packageName = nameMatch.group(1)!.trim();
      context.logger.info('📦 Detected package name: $packageName');
    }
  } catch (e) {
    context.logger.warn(
        'Could not read package name from pubspec.yaml, using default: $packageName');
  }

  await _createConfig(
    context,
    targetDir.path,
    stateManagement,
    flutterVersion,
  );

  return packageName;
}

Future<void> _createConfig(
  HookContext context,
  String projectPath,
  String stateManagement,
  String flutterVersion,
) async {
  try {
    final configDir = Directory('$projectPath/.cleanforge');
    await configDir.create(recursive: true);

    final configFile = File('$projectPath/.cleanforge/config.json');
    final projectName = projectPath.split(Platform.pathSeparator).last;

    final config = {
      'project_name': projectName,
      'package_name': projectName,
      'org': context.vars['org'] ?? 'com.example',
      'state_management': stateManagement,
      'router': context.vars['router'],
      'http': context.vars['http'],
      'serialization': context.vars['serialization'],
      'local_storage': context.vars['local_storage'],
      'error_handling': context.vars['error_handling'],
      'lean_domain': context.vars['lean_domain'],
      'flutter_version': flutterVersion,
      'created_at': DateTime.now().toIso8601String(),
    };

    await configFile
        .writeAsString(const JsonEncoder.withIndent('  ').convert(config));

    if (flutterVersion != 'system') {
      final fvmrcFile = File('$projectPath/.fvmrc');
      final fvmrcJson = const JsonEncoder.withIndent('  ').convert({
        'flutter': flutterVersion,
      });
      await fvmrcFile.writeAsString('$fvmrcJson\n');
    }
  } catch (e) {
    context.logger.err('❌ Error creating config.json: $e');
    exit(1);
  }
}
