import 'dart:convert';
import 'dart:io';
import 'package:mason/mason.dart';
import 'src/help_message.dart' as helpMessage;

Future<void> run(HookContext context) async {
  final progress =
      context.logger.progress('Finalizing CleanForge project setup');

  final projectPath = await _resolveProjectPath(context);
  final projectDir = Directory(projectPath);
  final libPath = '${projectDir.path}/lib';

  final state = (context.vars['state'] as String?)?.trim() ?? 'cubit';
  final router = (context.vars['router'] as String?)?.trim() ?? 'go_router';
  final http = (context.vars['http'] as String?)?.trim() ?? 'dio';
  final localStorage =
      (context.vars['local_storage'] as String?)?.trim() ?? 'none';
  final errorHandling =
      (context.vars['error_handling'] as String?)?.trim() ?? 'result';
  final leanDomain = context.vars['lean_domain'] as bool? ?? false;
  final usesBuildRunner = context.vars['uses_build_runner'] as bool? ?? false;

  // 1. Select presentation_<state> -> presentation and remove unused ones.
  await _selectPresentationFolder(
    '$libPath/features/home',
    selectedState: state,
  );

  // 1b. Clean up unused home test files for unselected state management stacks.
  await _pruneUnusedFeatureTests(
    '${projectDir.path}/test/features/home',
    featureSnake: 'home',
    selectedState: state,
  );

  // 2. Clean up unused DI files.
  final isBlocFamily = state == 'cubit' || state == 'bloc';
  if (!isBlocFamily) {
    await _deleteFileIfExists('$libPath/app/di/service_locator.dart');
  }
  if (state != 'riverpod') {
    await _deleteFileIfExists('$libPath/app/di/core_providers.dart');
  }
  if (state != 'getx') {
    await _deleteFileIfExists('$libPath/app/di/app_binding.dart');
  }

  // 3. Select router file (app_router_go.dart or app_router_auto.dart -> app_router.dart).
  if (router == 'go_router') {
    await _renameFileIfExists(
      '$libPath/routes/app_router_go.dart',
      '$libPath/routes/app_router.dart',
    );
    await _deleteFileIfExists('$libPath/routes/app_router_auto.dart');
  } else {
    await _renameFileIfExists(
      '$libPath/routes/app_router_auto.dart',
      '$libPath/routes/app_router.dart',
    );
    await _deleteFileIfExists('$libPath/routes/app_router_go.dart');
  }

  // 4. Clean up unused HTTP client.
  if (http == 'dio') {
    await _deleteDirIfExists(
      '$libPath/common/resources/network_resources/rest_client/clients/http_client',
    );
  } else {
    await _deleteDirIfExists(
      '$libPath/common/resources/network_resources/rest_client/clients/dio_client',
    );
  }

  // 5. Select local storage client or remove storage_resources if none.
  final storageDir = '$libPath/common/resources/storage_resources';
  if (localStorage == 'none') {
    await _deleteDirIfExists(storageDir);
  } else if (localStorage == 'shared_preferences') {
    await _renameFileIfExists(
      '$storageDir/local_client_prefs.dart',
      '$storageDir/local_client.dart',
    );
    await _deleteFileIfExists('$storageDir/local_client_hive.dart');
  } else if (localStorage == 'hive_ce') {
    await _renameFileIfExists(
      '$storageDir/local_client_hive.dart',
      '$storageDir/local_client.dart',
    );
    await _deleteFileIfExists('$storageDir/local_client_prefs.dart');
  }

  // 6. Clean up result.dart when using fpdart.
  if (errorHandling != 'result') {
    await _deleteFileIfExists('$libPath/common/core/utils/errors/result.dart');
  }

  // 7. Clean up UseCases when lean_domain is enabled.
  if (leanDomain) {
    await _deleteDirIfExists('$libPath/common/core/utils/use_cases');
    await _deleteDirIfExists('$libPath/features/home/domain/usecases');
  }

  // 8. Run flutter pub get, build_runner (if needed), and dart format.
  final hasFlutter = await _hasFlutter(projectDir);
  if (hasFlutter && context.vars['pub_offline'] != true) {
    try {
      context.logger.info('📦 Running flutter pub get...');
      final pubResult = await Process.run(
        'flutter',
        ['pub', 'get'],
        runInShell: true,
        workingDirectory: projectDir.path,
      );
      if (pubResult.exitCode != 0) {
        context.logger
            .warn(' flutter pub get exited with ${pubResult.exitCode}');
      }
    } catch (e) {
      context.logger.warn(' flutter pub get failed: $e');
    }

    if (usesBuildRunner) {
      try {
        context.logger.info('⚙️ Running build_runner...');
        final brResult = await Process.run(
          'dart',
          ['run', 'build_runner', 'build', '--delete-conflicting-outputs'],
          runInShell: true,
          workingDirectory: projectDir.path,
        );
        if (brResult.exitCode != 0) {
          context.logger.warn('build_runner exited with ${brResult.exitCode}');
        }
      } catch (e) {
        context.logger.warn('build_runner failed: $e');
      }
    }
  }

// Run dart fix and dart format
  try {
    final fixResult = await Process.run(
      'dart',
      ['fix', '--apply'],
      runInShell: true,
      workingDirectory: projectDir.path,
    );

    if (fixResult.exitCode == 0) {
      context.logger.success('Dart fixes applied successfully');
    } else {
      context.logger.warn(
        'Dart fix completed with warnings: ${fixResult.stderr}',
      );
    }

    final formatResult = await Process.run(
      'dart',
      ['format', '.'],
      runInShell: true,
      workingDirectory: projectDir.path,
    );

    if (formatResult.exitCode == 0) {
      context.logger.success('Code formatted successfully');
    } else {
      context.logger.err(
        'Formatting failed: ${formatResult.stderr}',
      );
    }
  } on ProcessException catch (e) {
    context.logger.err('Dart process execution failed: ${e.message}');
  }

  progress.complete('✅ Project setup completed');
  helpMessage.showHelpMessage(context);
  if (context.vars['invoked_via_cli'] != true) {
    context.logger.info(
      '\nTip: Standalone BrickHub templates are in maintenance mode. '
      'Install cleanforge_cli for Cubit/BLoC/Getx/Riverpod 3, cleanforge.yaml, '
      'AST method generation, and MCP support: '
      'dart pub global activate cleanforge_cli',
    );
  }
}

Future<String> _resolveProjectPath(HookContext context) async {
  try {
    final configFile = File('.cleanforge/config.json');
    if (await configFile.exists()) {
      final config =
          jsonDecode(await configFile.readAsString()) as Map<String, dynamic>;
      final mode = context.vars['mode'] as String?;
      if (mode == 'new_project') {
        return config['project_name'] as String? ?? '.';
      }
      return '.';
    }
  } catch (_) {}

  final projectName = (context.vars['project_name'] as String?)?.trim() ?? '';
  return projectName.isNotEmpty ? projectName : '.';
}

Future<bool> _hasFlutter(Directory workingDir) async {
  try {
    final res = await Process.run(
      'flutter',
      ['--version'],
      workingDirectory: workingDir.path,
      runInShell: true,
    );
    return res.exitCode == 0;
  } catch (_) {
    return false;
  }
}

Future<void> _selectPresentationFolder(
  String featureDirPath, {
  required String selectedState,
}) async {
  const allStates = ['cubit', 'bloc', 'riverpod', 'getx'];
  final selectedDir = Directory('$featureDirPath/presentation_$selectedState');
  final targetDir = Directory('$featureDirPath/presentation');

  if (await selectedDir.exists()) {
    if (await targetDir.exists()) {
      await targetDir.delete(recursive: true);
    }
    await selectedDir.rename(targetDir.path);
  }

  for (final state in allStates) {
    if (state == selectedState) continue;
    await _deleteDirIfExists('$featureDirPath/presentation_$state');
  }
}

Future<void> _deleteFileIfExists(String path) async {
  final file = File(path);
  if (await file.exists()) {
    await file.delete();
  }
}

Future<void> _deleteDirIfExists(String path) async {
  final dir = Directory(path);
  if (await dir.exists()) {
    await dir.delete(recursive: true);
  }
}

Future<void> _renameFileIfExists(String fromPath, String toPath) async {
  final from = File(fromPath);
  if (await from.exists()) {
    final to = File(toPath);
    if (await to.exists()) {
      await to.delete();
    }
    await from.rename(toPath);
  }
}

Future<void> _pruneUnusedFeatureTests(
  String testDirPath, {
  required String featureSnake,
  required String selectedState,
}) async {
  final suffixByState = <String, String>{
    'cubit': '${featureSnake}_cubit_test.dart',
    'bloc': '${featureSnake}_bloc_test.dart',
    'riverpod': '${featureSnake}_provider_test.dart',
    'getx': '${featureSnake}_controller_test.dart',
  };
  for (final entry in suffixByState.entries) {
    if (entry.key == selectedState) continue;
    await _deleteFileIfExists('$testDirPath/${entry.value}');
  }
}
