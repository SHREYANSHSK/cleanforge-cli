import 'dart:convert';
import 'dart:io';

import 'package:mason_logger/mason_logger.dart';
import 'package:path/path.dart' as p;

/// Result of resolving which Flutter executable to invoke.
class FlutterExecutionMode {
  /// Creates a [FlutterExecutionMode].
  const FlutterExecutionMode({
    required this.useFvm,
    required this.executable,
    required this.baseArgs,
    required this.fvmInstalled,
  });

  /// Whether `fvm flutter` is active for this invocation.
  final bool useFvm;

  /// Executable name (`'fvm'` or `'flutter'`).
  final String executable;

  /// Base arguments before the Flutter subcommand (e.g. `['flutter']` for FVM).
  final List<String> baseArgs;

  /// Whether `fvm` was detected on `PATH`.
  final bool fvmInstalled;

  /// Human-readable label for the active Flutter command.
  String get displayCommand => useFvm ? 'fvm flutter' : 'flutter';
}

/// Manages Flutter SDK version pinning, Dart SDK constraint mapping,
/// `.fvmrc` generation, and `fvm` detection.
class FlutterSdkManager {
  const FlutterSdkManager._();

  /// Supported Flutter SDK versions (including `'system'` fallback).
  static const supportedVersions = <String>[
    '3.50.2',
    '3.47.9',
    '3.44.9',
    'system',
  ];

  /// Default Flutter SDK version when none is specified.
  static const defaultFlutterVersion = '3.50.2';

  /// Default Dart SDK constraint when `flutter_version` is `'system'` or
  /// unknown.
  static const defaultDartSdkConstraint = '^3.12.0';

  /// Mapping of supported Flutter SDK versions to Dart SDK `pubspec.yaml`
  /// constraints.
  static const flutterToDartSdkMap = <String, String>{
    '3.50.2': '^3.14.0',
    '3.47.9': '^3.13.0',
    '3.44.9': '^3.12.0',
    'system': '^3.12.0',
  };

  /// Returns the Dart SDK constraint for [flutterVersion].
  static String dartSdkConstraintFor(String flutterVersion) {
    return flutterToDartSdkMap[flutterVersion] ?? defaultDartSdkConstraint;
  }

  /// Writes `.fvmrc` in [projectDir] when [flutterVersion] != `'system'`.
  ///
  /// Returns the written [File], or `null` if [flutterVersion] is `'system'`.
  static Future<File?> writeFvmrc(
    Directory projectDir,
    String flutterVersion,
  ) async {
    if (flutterVersion == 'system') {
      return null;
    }

    if (!await projectDir.exists()) {
      await projectDir.create(recursive: true);
    }

    final fvmrcFile = File(p.join(projectDir.path, '.fvmrc'));
    final content = const JsonEncoder.withIndent('  ').convert({
      'flutter': flutterVersion,
    });
    await fvmrcFile.writeAsString('$content\n');
    return fvmrcFile;
  }

  /// Detects whether `fvm` is installed on the host `PATH`.
  static Future<bool> isFvmAvailable() async {
    try {
      final result = await Process.run(
        'fvm',
        ['--version'],
        runInShell: true,
      );
      return result.exitCode == 0;
    } catch (_) {
      return false;
    }
  }

  /// Resolves whether `fvm flutter` or system `flutter` should be used for
  /// [flutterVersion] and logs the active mode when [logger] is provided.
  static Future<FlutterExecutionMode> resolveExecutionMode(
    String flutterVersion, {
    Logger? logger,
    Future<bool> Function()? fvmChecker,
  }) async {
    if (flutterVersion == 'system') {
      logger?.info('Using system flutter (flutter_version: system).');
      return const FlutterExecutionMode(
        useFvm: false,
        executable: 'flutter',
        baseArgs: [],
        fvmInstalled: false,
      );
    }

    final fvmInstalled = await (fvmChecker ?? isFvmAvailable)();
    if (fvmInstalled) {
      logger?.info(
        'FVM detected: fvm flutter is active for Flutter $flutterVersion.',
      );
      return const FlutterExecutionMode(
        useFvm: true,
        executable: 'fvm',
        baseArgs: ['flutter'],
        fvmInstalled: true,
      );
    }

    logger?.info(
      'FVM not found on PATH: falling back to system flutter '
      '(pinned $flutterVersion in .fvmrc).',
    );
    return const FlutterExecutionMode(
      useFvm: false,
      executable: 'flutter',
      baseArgs: [],
      fvmInstalled: false,
    );
  }
}
