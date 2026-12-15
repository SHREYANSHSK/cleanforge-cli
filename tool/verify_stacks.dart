import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:cleanforge_cli/cleanforge_cli.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:path/path.dart' as p;

class _StackMatrixCase {
  const _StackMatrixCase({
    required this.name,
    required this.state,
    required this.router,
    required this.http,
    required this.serialization,
    this.localStorage = 'none',
    this.errorHandling = 'result',
    this.leanDomain = false,
  });

  final String name;
  final String state;
  final String router;
  final String http;
  final String serialization;
  final String localStorage;
  final String errorHandling;
  final bool leanDomain;
}

Future<void> main() async {
  const matrix = <_StackMatrixCase>[
    _StackMatrixCase(
      name: 'cubit_go_dio_dart3_strict',
      state: 'cubit',
      router: 'go_router',
      http: 'dio',
      serialization: 'dart3',
      leanDomain: false,
    ),
    _StackMatrixCase(
      name: 'bloc_go_http_json_lean',
      state: 'bloc',
      router: 'go_router',
      http: 'http',
      serialization: 'json_serializable',
      leanDomain: true,
    ),
    _StackMatrixCase(
      name: 'riverpod_go_dio_freezed_hive',
      state: 'riverpod',
      router: 'go_router',
      http: 'dio',
      serialization: 'freezed',
      localStorage: 'hive_ce',
    ),
    _StackMatrixCase(
      name: 'getx_go_dio_dart3_lean',
      state: 'getx',
      router: 'go_router',
      http: 'dio',
      serialization: 'dart3',
      leanDomain: true,
    ),
    _StackMatrixCase(
      name: 'cubit_auto_dio_dart3_fpdart',
      state: 'cubit',
      router: 'auto_route',
      http: 'dio',
      serialization: 'dart3',
      errorHandling: 'fpdart',
    ),
    _StackMatrixCase(
      name: 'bloc_auto_dio_dart3_fpdart',
      state: 'bloc',
      router: 'auto_route',
      http: 'dio',
      serialization: 'dart3',
      errorHandling: 'fpdart',
    ),
  ];

  final hasFlutter = await _hasFlutterCli();
  final originalCwd = Directory.current;
  final workspace = Directory.systemTemp.createTempSync('cleanforge_matrix_');
  final logger = Logger(level: Level.info);

  try {
    for (final stack in matrix) {
      logger.info('=== Verifying stack: ${stack.name} ===');
      final appName = 'app_${stack.name}';
      final projectDir = Directory(p.join(workspace.path, appName));
      if (!hasFlutter) {
        projectDir.createSync(recursive: true);
      }

      final runner = CleanforgeCommandRunner(
        logger: Logger(level: Level.quiet),
      );

      // 1. create
      Directory.current = workspace;
      final createCode = await runner.run([
        'create',
        appName,
        '--state',
        stack.state,
        '--router',
        stack.router,
        '--http',
        stack.http,
        '--serialization',
        stack.serialization,
        '--local-storage',
        stack.localStorage,
        '--error-handling',
        stack.errorHandling,
        if (stack.leanDomain) '--lean' else '--no-lean',
        if (!hasFlutter) '--yes',
        '--no-interactive',
      ]);
      _assert(
        createCode == ExitCode.success.code,
        'create failed for ${stack.name} (exit $createCode)',
      );

      // Verify home test file exists
      final homeTestSuffix = _testSuffixForState(stack.state);
      final homeTestFile = File(
        p.join(projectDir.path, 'test', 'features', 'home',
            'home_$homeTestSuffix'),
      );
      _assert(
        homeTestFile.existsSync(),
        'Missing home test file for ${stack.name}: ${homeTestFile.path}',
      );

      // 2. feature orders
      Directory.current = projectDir;
      final featureCode = await runner.run([
        'feature',
        'orders',
        if (stack.leanDomain) '--lean' else '--no-lean',
      ]);
      _assert(
        featureCode == ExitCode.success.code,
        'feature orders failed for ${stack.name} (exit $featureCode)',
      );

      final ordersTestFile = File(
        p.join(
          projectDir.path,
          'test',
          'features',
          'orders',
          'orders_$homeTestSuffix',
        ),
      );
      _assert(
        ordersTestFile.existsSync(),
        'Missing orders test file for ${stack.name}: ${ordersTestFile.path}',
      );

      // 3. method orders getOrders
      final methodCode = await runner.run([
        'method',
        'orders',
        'getOrders',
        '--return',
        'List<Orders>',
        '--params',
        'String userId, int page',
        '--no-interactive',
      ]);
      _assert(
        methodCode == ExitCode.success.code,
        'method getOrders failed for ${stack.name} (exit $methodCode)',
      );

      // Verify UseCase existence matches leanDomain
      final useCaseFile = File(
        p.join(
          projectDir.path,
          'lib',
          'features',
          'orders',
          'domain',
          'usecases',
          'get_orders_usecase.dart',
        ),
      );
      if (stack.leanDomain) {
        _assert(
          !useCaseFile.existsSync(),
          'UseCase should NOT exist in lean mode for ${stack.name}',
        );
      } else {
        _assert(
          useCaseFile.existsSync(),
          'UseCase should exist in strict mode for ${stack.name}',
        );
      }

      // Verify zero Dart syntax errors across all generated .dart files
      final dartFiles = projectDir
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'));
      for (final file in dartFiles) {
        final content = file.readAsStringSync();
        final parsed = parseString(content: content, throwIfDiagnostics: false);
        _assert(
          parsed.errors.isEmpty,
          'Syntax errors in ${p.relative(file.path, from: projectDir.path)} '
          '(${stack.name}): ${parsed.errors}',
        );
      }

      // 4. remove orders --force
      final removeCode = await runner.run(['remove', 'orders', '--force']);
      _assert(
        removeCode == ExitCode.success.code,
        'remove orders failed for ${stack.name} (exit $removeCode)',
      );

      // Verify zero orphaned CLEANFORGE:orders markers remain
      final remainingDartFiles = projectDir
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'));
      for (final file in remainingDartFiles) {
        final content = file.readAsStringSync();
        _assert(
          !content.contains('CLEANFORGE:orders'),
          'Orphaned CLEANFORGE:orders marker in ${file.path} (${stack.name})',
        );
      }

      logger.success('PASS: ${stack.name}');
    }

    logger.success(
      'All ${matrix.length} stack matrix configurations verified cleanly!',
    );
  } finally {
    Directory.current = originalCwd;
    if (workspace.existsSync()) {
      workspace.deleteSync(recursive: true);
    }
  }
}

String _testSuffixForState(String state) {
  return switch (state) {
    'cubit' => 'cubit_test.dart',
    'bloc' => 'bloc_test.dart',
    'riverpod' => 'provider_test.dart',
    'getx' => 'controller_test.dart',
    _ => throw StateError('Unknown state: $state'),
  };
}

Future<bool> _hasFlutterCli() async {
  try {
    final result =
        await Process.run('flutter', ['--version'], runInShell: true);
    return result.exitCode == 0;
  } catch (_) {
    return false;
  }
}

void _assert(bool condition, String message) {
  if (!condition) {
    throw StateError(message);
  }
}
