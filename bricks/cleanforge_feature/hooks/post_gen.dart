import 'dart:io';
import 'package:mason/mason.dart';
import 'src/help_message.dart' as showFeatureHelpMsg;

Future<void> run(HookContext context) async {
  final projectDir = Directory.current;
  final featureName = (context.vars['feat'] as String?)?.trim() ?? '';
  final projectName = (context.vars['project_name'] as String?)?.trim() ?? '';
  final state = (context.vars['state'] as String?)?.trim() ?? 'cubit';
  final router = (context.vars['router'] as String?)?.trim() ?? 'go_router';
  final leanDomain = context.vars['lean_domain'] as bool? ?? false;
  final usesBuildRunner = context.vars['uses_build_runner'] as bool? ?? false;
  final generateTests = context.vars['generate_tests'] as bool? ?? true;

  if (featureName.isEmpty || projectName.isEmpty) {
    context.logger.err('Error: feat or project_name is missing.');
    return;
  }

  final snake = featureName.snakeCase;
  final camel = featureName.camelCase;
  final pascal = featureName.pascalCase;
  final featurePath = 'lib/features/$snake';

  // 1. Select presentation_<state> -> presentation and prune unused ones.
  await _selectPresentationFolder(featurePath, selectedState: state);

  // 1b. Prune unused or disabled feature test files.
  await _handleFeatureTests(
    'test/features/$snake',
    featureSnake: snake,
    selectedState: state,
    generateTests: generateTests,
  );

  // 2. Remove domain/usecases if lean_domain is enabled.
  if (leanDomain) {
    final usecasesDir = Directory('$featurePath/domain/usecases');
    if (await usecasesDir.exists()) {
      await usecasesDir.delete(recursive: true);
    }
  }

  // 3. Wire app_routes.dart.
  final routesFile = File('lib/routes/app_routes.dart');
  if (await routesFile.exists()) {
    final content = await routesFile.readAsString();
    if (content.contains('}')) {
      final updated = _injectScopedBlock(
        content,
        featureName: snake,
        code: "  static const $camel = '/$snake';",
        indent: '  ',
        insertOffset: (src) => src.lastIndexOf('}'),
      );
      await routesFile.writeAsString(updated);
      context.logger.info('✅ Updated app_routes.dart with route: /$snake');
    }
  }

  // 4. Wire app_router.dart (go_router or auto_route).
  final routerFile = File('lib/routes/app_router.dart');
  if (await routerFile.exists()) {
    var content = await routerFile.readAsString();
    final importBuffer = StringBuffer()
      ..writeln(
        "import 'package:$projectName/features/$snake/presentation/pages/${snake}_page.dart';",
      );
    if (state == 'getx' && router == 'go_router') {
      importBuffer.write(
        "import 'package:$projectName/features/$snake/presentation/bindings/${snake}_binding.dart';",
      );
    }

    content = _injectScopedBlock(
      content,
      featureName: snake,
      code: importBuffer.toString().trimRight(),
      insertOffset: (_) => 0,
      blockMatcher: (existing) => existing.contains('import '),
    );

    if (router == 'go_router') {
      final listStart = content.indexOf('routes: [');
      if (listStart != -1) {
        final listEnd = content.indexOf('],', listStart);
        if (listEnd != -1) {
          final hasExisting = _hasMatchingBlock(
            content,
            snake,
            (existing) => existing.contains('GoRoute('),
          );
          if (!hasExisting) {
            content =
                _ensureTrailingCommaBeforeListEnd(content, listStart, listEnd);
          }

          final bindingCall = state == 'getx'
              ? '          ${pascal}Binding().dependencies();\n'
              : '';
          final routeCode = '''      GoRoute(
        path: AppRoutes.$camel,
        name: AppRoutes.$camel,
        builder: (context, state) {
$bindingCall          return const ${pascal}Page();
        },
      ),''';

          content = _injectScopedBlock(
            content,
            featureName: snake,
            code: routeCode,
            indent: '      ',
            blockMatcher: (existing) => existing.contains('GoRoute('),
            insertOffset: (src) {
              final start = src.indexOf('routes: [');
              return src.indexOf('],', start);
            },
          );
          await routerFile.writeAsString(content);
          context.logger
              .info('✅ Updated app_router.dart (go_router) with ${pascal}Page');
        }
      }
    } else if (router == 'auto_route') {
      final listStart = content.indexOf('List<AutoRoute> get routes => [');
      if (listStart != -1) {
        final listEnd = content.indexOf('];', listStart);
        if (listEnd != -1) {
          final hasExisting = _hasMatchingBlock(
            content,
            snake,
            (existing) => existing.contains('AutoRoute('),
          );
          if (!hasExisting) {
            content =
                _ensureTrailingCommaBeforeListEnd(content, listStart, listEnd);
          }

          final routeCode = '''        AutoRoute(
          page: ${pascal}Route.page,
          path: AppRoutes.$camel,
        ),''';

          content = _injectScopedBlock(
            content,
            featureName: snake,
            code: routeCode,
            indent: '        ',
            blockMatcher: (existing) => existing.contains('AutoRoute('),
            insertOffset: (src) {
              final start = src.indexOf('List<AutoRoute> get routes => [');
              return src.indexOf('];', start);
            },
          );
          await routerFile.writeAsString(content);
          context.logger.info(
              '✅ Updated app_router.dart (auto_route) with ${pascal}Route');
        }
      }
    }
  }

  // 5. Wire service_locator.dart for cubit/bloc.
  if (state == 'cubit' || state == 'bloc') {
    final slFile = File('lib/app/di/service_locator.dart');
    if (await slFile.exists()) {
      var content = await slFile.readAsString();
      final imports = StringBuffer()
        ..writeln(
          "import 'package:$projectName/features/$snake/data/datasources/local/${snake}_local_datasource.dart';",
        )
        ..writeln(
          "import 'package:$projectName/features/$snake/data/datasources/remote/${snake}_remote_datasource.dart';",
        )
        ..writeln(
          "import 'package:$projectName/features/$snake/data/repositories/${snake}_repository_impl.dart';",
        )
        ..writeln(
          "import 'package:$projectName/features/$snake/domain/repositories/${snake}_repository.dart';",
        );
      if (!leanDomain) {
        imports.writeln(
          "import 'package:$projectName/features/$snake/domain/usecases/${snake}_usecase.dart';",
        );
      }
      if (state == 'cubit') {
        imports.write(
          "import 'package:$projectName/features/$snake/presentation/cubit/${snake}_cubit.dart';",
        );
      } else {
        imports.write(
          "import 'package:$projectName/features/$snake/presentation/bloc/${snake}_bloc.dart';",
        );
      }

      content = _injectScopedBlock(
        content,
        featureName: snake,
        code: imports.toString().trimRight(),
        insertOffset: (_) => 0,
        blockMatcher: (existing) => existing.contains('import '),
      );

      final regBuffer = StringBuffer()
        ..writeln(
          '  sl.registerLazySingleton<${pascal}RemoteDataSource>(() => ${pascal}RemoteDataSourceImpl(sl<RestClient>()));',
        )
        ..writeln(
          '  sl.registerLazySingleton<${pascal}LocalDataSource>(() => ${pascal}LocalDataSourceImpl());',
        )
        ..writeln(
          '  sl.registerLazySingleton<${pascal}Repository>(() => ${pascal}RepositoryImpl(remoteDataSource: sl<${pascal}RemoteDataSource>(), localDataSource: sl<${pascal}LocalDataSource>()));',
        );
      if (!leanDomain) {
        regBuffer.writeln(
          '  sl.registerLazySingleton<Get${pascal}UseCase>(() => Get${pascal}UseCase(sl<${pascal}Repository>()));',
        );
      }

      final className = state == 'cubit' ? '${pascal}Cubit' : '${pascal}Bloc';
      if (!leanDomain) {
        regBuffer.write(
          '  sl.registerFactory<$className>(() => $className(get${pascal}UseCase: sl<Get${pascal}UseCase>()));',
        );
      } else {
        regBuffer.write(
          '  sl.registerFactory<$className>(() => $className(${camel}Repository: sl<${pascal}Repository>()));',
        );
      }

      content = _injectScopedBlock(
        content,
        featureName: snake,
        code: regBuffer.toString().trimRight(),
        indent: '  ',
        blockMatcher: (existing) => existing.contains('sl.register'),
        insertOffset: (src) => src.lastIndexOf('}'),
      );
      await slFile.writeAsString(content);
      context.logger.info('✅ Updated service_locator.dart with $className');
    }
  }

  // 6. Wire api_endpoints.dart.
  final apiEndpointsFile =
      File('lib/common/resources/network_resources/api_endpoints.dart');
  if (await apiEndpointsFile.exists()) {
    final apiContent = await apiEndpointsFile.readAsString();
    if (apiContent.contains('}')) {
      final updated = _injectScopedBlock(
        apiContent,
        featureName: snake,
        code:
            '  static String ${camel}DataEndPointById(id) => "/api/sample/$snake/\$id";',
        indent: '  ',
        insertOffset: (src) => src.lastIndexOf('}'),
      );
      await apiEndpointsFile.writeAsString(updated);
      context.logger.info('✅ Updated api_endpoints.dart');
    }
  }

  // 7. Run build_runner if needed and dart format.
  if (usesBuildRunner) {
    try {
      final brResult = await Process.run(
        'dart',
        ['run', 'build_runner', 'build', '--delete-conflicting-outputs'],
        runInShell: true,
      );
      if (brResult.exitCode == 0) {
        context.logger.success('✅ build_runner completed.');
      }
      if (brResult.exitCode != 0) {
        context.logger.warn(
          'Feature added, but generated routes could not be updated. You can try running "dart run build_runner build --delete-conflicting-outputs" manually.',
        );
        context.logger.warn(
          'build_runner exited with code ${brResult.exitCode}: '
          '${brResult.stderr}',
        );
      }
    } on ProcessException catch (e) {
      context.logger.warn(
        'Feature added, but generated routes could not be updated. You can try running "dart run build_runner build --delete-conflicting-outputs" manually.',
      );
      context.logger.err('Failed to run build_runner: $e');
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
        'Feature added, but dart fix completed with warnings: ${fixResult.stderr}',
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

  context.logger.success('🎉 Feature "$featureName" added successfully!');
  showFeatureHelpMsg.showFeatureHelpMessage(context, featureName);
  if (context.vars['invoked_via_cli'] != true) {
    context.logger.info(
      '\nTip: Standalone BrickHub templates are in maintenance mode. '
      'Install cleanforge_cli for Cubit/BLoC/Getx/Riverpod 3, cleanforge.yaml, '
      'AST method generation, and MCP support: '
      'dart pub global activate cleanforge_cli',
    );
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
    final dir = Directory('$featureDirPath/presentation_$state');
    if (await dir.exists()) {
      await dir.delete(recursive: true);
    }
  }
}

RegExp _scopedBlockRegExp(String featureName) {
  final start = RegExp.escape('// [CLEANFORGE:$featureName:START]');
  final end = RegExp.escape('// [CLEANFORGE:$featureName:END]');
  return RegExp(
    '^[ \\t]*$start[ \\t]*\\r?\\n[\\s\\S]*?^[ \\t]*$end[ \\t]*',
    multiLine: true,
  );
}

bool _hasMatchingBlock(
  String content,
  String featureName,
  bool Function(String existingBlock) matcher,
) {
  for (final match in _scopedBlockRegExp(featureName).allMatches(content)) {
    if (matcher(match.group(0)!)) {
      return true;
    }
  }
  return false;
}

String _injectScopedBlock(
  String content, {
  required String featureName,
  required String code,
  required int Function(String src) insertOffset,
  String indent = '',
  bool Function(String existingBlock)? blockMatcher,
}) {
  final wrapped = '$indent// [CLEANFORGE:$featureName:START]\n'
      '${code.trimRight()}\n'
      '$indent// [CLEANFORGE:$featureName:END]';

  for (final match in _scopedBlockRegExp(featureName).allMatches(content)) {
    final existing = match.group(0)!;
    if (blockMatcher == null || blockMatcher(existing)) {
      return content.replaceRange(match.start, match.end, wrapped);
    }
  }

  final offset = insertOffset(content);
  return '${content.substring(0, offset)}$wrapped\n${content.substring(offset)}';
}

String _ensureTrailingCommaBeforeListEnd(
  String content,
  int listStart,
  int listEnd,
) {
  final slice = content.substring(listStart, listEnd);
  final lines = slice.split('\n');
  for (var i = lines.length - 1; i >= 0; i--) {
    final withoutComment =
        lines[i].replaceFirst(RegExp(r'//.*$'), '').trimRight();
    if (withoutComment.isEmpty) continue;
    if (withoutComment.endsWith(',') || withoutComment.endsWith('[')) {
      return content;
    }
    var offsetInSlice = 0;
    for (var j = 0; j < i; j++) {
      offsetInSlice += lines[j].length + 1;
    }
    final insertAt = listStart + offsetInSlice + withoutComment.length;
    return '${content.substring(0, insertAt)},${content.substring(insertAt)}';
  }
  return content;
}

Future<void> _handleFeatureTests(
  String testDirPath, {
  required String featureSnake,
  required String selectedState,
  required bool generateTests,
}) async {
  final testDir = Directory(testDirPath);
  if (!await testDir.exists()) return;
  if (!generateTests) {
    await testDir.delete(recursive: true);
    return;
  }
  final fileByState = <String, String>{
    'cubit': '${featureSnake}_cubit_test.dart',
    'bloc': '${featureSnake}_bloc_test.dart',
    'riverpod': '${featureSnake}_provider_test.dart',
    'getx': '${featureSnake}_controller_test.dart',
  };
  for (final entry in fileByState.entries) {
    if (entry.key == selectedState) continue;
    final file = File('$testDirPath/${entry.value}');
    if (await file.exists()) {
      await file.delete();
    }
  }
}
