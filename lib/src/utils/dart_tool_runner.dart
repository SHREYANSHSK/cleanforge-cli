import 'dart:io';

import 'package:mason_logger/mason_logger.dart';
import 'package:path/path.dart' as p;

/// Utility for running Dart tooling (`build_runner`, `dart format`, `dart fix`)
/// inside a target project directory.
class DartToolRunner {
  const DartToolRunner._();

  /// Runs `dart run build_runner build --delete-conflicting-outputs` inside
  /// [projectDir] when `.dart_tool/package_config.json` exists.
  static Future<bool> runBuildRunner(
    Directory projectDir, {
    Logger? logger,
  }) async {
    final packageConfig = File(
      p.join(projectDir.path, '.dart_tool', 'package_config.json'),
    );
    if (!packageConfig.existsSync()) {
      logger?.detail(
        'Skipping build_runner: .dart_tool/package_config.json not found.',
      );
      return false;
    }

    try {
      final result = await Process.run(
        'dart',
        ['run', 'build_runner', 'build', '--delete-conflicting-outputs'],
        runInShell: true,
        workingDirectory: projectDir.path,
      );
      if (result.exitCode == 0) {
        logger?.detail('build_runner completed successfully.');
        return true;
      }
      logger?.warn(
        'build_runner exited with code ${result.exitCode}: ${result.stderr}',
      );
      return false;
    } on ProcessException catch (e) {
      logger?.warn('Failed to run build_runner: ${e.message}');
      return false;
    }
  }

  /// Formats [filePaths] with `dart format`.
  static Future<bool> formatFiles(
    List<String> filePaths, {
    Directory? workingDirectory,
    Logger? logger,
  }) async {
    if (filePaths.isEmpty) return true;
    try {
      final result = await Process.run(
        'dart',
        ['format', ...filePaths],
        runInShell: true,
        workingDirectory: workingDirectory?.path,
      );
      if (result.exitCode == 0) {
        logger?.detail('Formatted ${filePaths.length} file(s).');
        return true;
      }
      logger?.warn('dart format exited with code ${result.exitCode}.');
      return false;
    } on ProcessException catch (e) {
      logger?.warn('Failed to run dart format: ${e.message}');
      return false;
    }
  }
}
