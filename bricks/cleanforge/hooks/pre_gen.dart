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
  var projectName = (context.vars['project_name'] as String?)?.trim() ?? '';
  final stateManagement =
      (context.vars['state_management'] as String?)?.trim() ??
          (context.vars['state'] as String?)?.trim() ??
          'getx';
  final flutterVersion =
      (context.vars['flutter_version'] as String?)?.trim() ?? '3.50.2';

  // Ensure Phase 2 template variables always have safe defaults.
  context.vars['flutter_version'] = flutterVersion;
  context.vars['dart_sdk_constraint'] =
      (context.vars['dart_sdk_constraint'] as String?)?.trim() ??
          _flutterToDartSdk[flutterVersion] ??
          '^3.12.0';
  context.vars['state'] =
      (context.vars['state'] as String?)?.trim() ?? stateManagement;
  context.vars['state_management'] = stateManagement;
  context.vars['router'] =
      (context.vars['router'] as String?)?.trim() ?? 'go_router';
  context.vars['http'] = (context.vars['http'] as String?)?.trim() ?? 'dio';
  context.vars['serialization'] =
      (context.vars['serialization'] as String?)?.trim() ?? 'dart3';
  context.vars['local_storage'] =
      (context.vars['local_storage'] as String?)?.trim() ?? 'none';
  context.vars['error_handling'] =
      (context.vars['error_handling'] as String?)?.trim() ?? 'result';
  context.vars['lean_domain'] = context.vars['lean_domain'] ?? false;
  context.vars['generate_rules'] = context.vars['generate_rules'] ?? true;

  context.logger.info(
      '🔧 Mode: ${mode == "new_project" ? "Creating New Project" : "Using Existing Project"}');
  context.logger.info('🧠 State Management: $stateManagement');

  if (mode == 'new_project') {
    await _handleNewProject(
      context,
      projectName,
      stateManagement,
      flutterVersion,
    );
    // For new projects, package_name is same as project_name
    context.vars['package_name'] = projectName;
  } else {
    // For existing projects, detect package name from pubspec.yaml
    final packageName = await _handleExistingProject(
      context,
      projectName,
      stateManagement,
      flutterVersion,
    );
    context.vars['project_name'] = '.'; // For file generation path
    context.vars['package_name'] = packageName; // For imports
  }
}

/// Checks whether FVM is installed and has [flutterVersion] cached locally.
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

/// Handle creation of a new Flutter project
Future<void> _handleNewProject(
  HookContext context,
  String projectName,
  String stateManagement,
  String flutterVersion,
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

  // Validate Flutter project name syntax
  final isValidName = RegExp(r'^[a-z][a-z0-9_]*$').hasMatch(projectName);
  if (!isValidName) {
    context.logger.err(
      '''
❌ Invalid project name: "$projectName"
👉 Flutter project names must follow these rules:
   • Only lowercase letters, numbers, and underscores
   • Must start with a lowercase letter
   • No spaces or hyphens allowed
Example: my_flutter_app
''',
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
    ];

    try {
      // Include org and description only for new project creation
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
              '⚠️ flutter create hit a pub/network error (exit 69). Retrying with --no-pub...');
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
          context.logger
              .err('❌ Flutter project creation failed with exit code $exitCode.');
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
    context.logger.warn(
        '⚠️ Folder "$projectName" already exists. Skipping flutter create.');
  }

  // Create .cleanforge directory, config.json, and .fvmrc (if pinned)
  await _createConfig(context, projectName, stateManagement, flutterVersion);

  context.logger.success(
      '🎯 Pre-generation setup complete! You can now generate features inside $projectName.');
}

/// Handle using an existing Flutter project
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
      '''
❌ Error: Not a valid Flutter project!
👉 Please ensure you are in a Flutter project directory or specify a valid project path.
   Expected to find: pubspec.yaml
   Current directory: ${targetDir.path}
''',
    );
    exit(1);
  }

  // Read package name from pubspec.yaml
  String packageName = 'my_app';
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
        '⚠️ Could not read package name from pubspec.yaml, using default: $packageName');
  }

  final actualProjectName = targetDir.path.split(Platform.pathSeparator).last;
  context.logger.info('📦 Using existing project: $actualProjectName');
  context.logger.info('📁 Project path: ${targetDir.path}');

  // Create .cleanforge directory, config.json, and .fvmrc (if pinned)
  await _createConfig(
    context,
    targetDir.path,
    stateManagement,
    flutterVersion,
  );

  context.logger.success(
      '🎯 Configuration complete! You can now generate features in this project.');

  return packageName;
}

/// Create .cleanforge directory, config.json, and optional .fvmrc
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
      'state_management': stateManagement,
      'flutter_version': flutterVersion,
      'created_at': DateTime.now().toIso8601String(),
    };

    await configFile
        .writeAsString(const JsonEncoder.withIndent('  ').convert(config));

    context.logger.info('🧩 Created .cleanforge/config.json');

    if (flutterVersion != 'system') {
      final fvmrcFile = File('$projectPath/.fvmrc');
      final fvmrcJson = const JsonEncoder.withIndent('  ').convert({
        'flutter': flutterVersion,
      });
      await fvmrcFile.writeAsString('$fvmrcJson\n');
      context.logger.info('📌 Created .fvmrc (flutter: $flutterVersion)');
    }
  } catch (e) {
    context.logger.err('❌ Error creating config.json: $e');
    exit(1);
  }
}
