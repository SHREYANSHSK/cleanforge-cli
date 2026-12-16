import 'dart:convert';
import 'dart:io';

import 'package:cleanforge_cli/cleanforge_cli.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:mocktail/mocktail.dart';
import 'package:path/path.dart' as p;
import 'package:pub_updater/pub_updater.dart';
import 'package:test/test.dart';

class _MockPubUpdater extends Mock implements PubUpdater {}

Future<bool> _hasFlutterCli() async {
  try {
    final result =
        await Process.run('flutter', ['--version'], runInShell: true);
    return result.exitCode == 0;
  } catch (_) {
    return false;
  }
}

void main() {
  group('Phase 2 lifecycle & rollback integration test', () {
    late Directory originalCwd;
    late Directory tempDir;
    late CleanforgeCommandRunner runner;

    setUp(() {
      originalCwd = Directory.current;
      tempDir = Directory.systemTemp.createTempSync('cleanforge_lifecycle_');

      final pubUpdater = _MockPubUpdater();
      when(() => pubUpdater.getLatestVersion(any()))
          .thenAnswer((_) async => packageVersion);
      when(
        () => pubUpdater.isUpToDate(
          packageName: any(named: 'packageName'),
          currentVersion: any(named: 'currentVersion'),
        ),
      ).thenAnswer((_) async => true);

      runner = CleanforgeCommandRunner(
        logger: Logger(level: Level.quiet),
        pubUpdater: pubUpdater,
      );
    });

    tearDown(() {
      Directory.current = originalCwd;
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    test(
      'create (--preset production) -> feature (silent) -> remove --force '
      'rolls back files and scoped registrations cleanly',
      () async {
        const projectName = 'demo_app';
        const featureName = 'orders';
        final projectDir = Directory(p.join(tempDir.path, projectName));

        final hasFlutter = await _hasFlutterCli();
        if (!hasFlutter) {
          projectDir.createSync(recursive: true);
        }

        // 1. Create project non-interactively with production preset + pinned SDK
        Directory.current = tempDir;
        final createCode = await runner.run([
          'create',
          projectName,
          '--preset',
          'production',
          '--flutter-version',
          '3.50.2',
          if (!hasFlutter) '--yes',
          '--no-interactive',
        ]);
        expect(createCode, equals(ExitCode.success.code));

        // 2. Assert cleanforge.yaml, .fvmrc, and pubspec.yaml SDK constraint
        final yamlFile = File(p.join(projectDir.path, 'cleanforge.yaml'));
        expect(yamlFile.existsSync(), isTrue);
        final loadedConfig = CleanforgeConfig.fromYamlFile(yamlFile);
        expect(loadedConfig.flutterVersion, equals('3.50.2'));
        expect(loadedConfig.state, equals('cubit'));
        expect(loadedConfig.router, equals('go_router'));
        expect(loadedConfig.http, equals('dio'));
        expect(loadedConfig.serialization, equals('dart3'));
        expect(loadedConfig.localStorage, equals('none'));
        expect(loadedConfig.errorHandling, equals('result'));
        expect(loadedConfig.leanDomain, isFalse);

        final fvmrcFile = File(p.join(projectDir.path, '.fvmrc'));
        expect(fvmrcFile.existsSync(), isTrue);
        final fvmrcJson =
            jsonDecode(fvmrcFile.readAsStringSync()) as Map<String, dynamic>;
        expect(fvmrcJson['flutter'], equals('3.50.2'));

        final pubspecContent =
            File(p.join(projectDir.path, 'pubspec.yaml')).readAsStringSync();
        expect(pubspecContent, contains("sdk: '^3.14.0'"));

        // 3. Run cleanforge feature orders silently inside demo_app
        Directory.current = projectDir;
        final featureCode = await runner.run(['feature', featureName]);
        expect(featureCode, equals(ExitCode.success.code));

        // 4. Assert feature files & scoped markers exist in DI/router/endpoints
        final ordersFeatureDir = Directory(
          p.join(projectDir.path, 'lib', 'features', featureName),
        );
        expect(ordersFeatureDir.existsSync(), isTrue);
        expect(
          File(p.join(ordersFeatureDir.path, 'presentation', 'pages',
                  'orders_page.dart'))
              .existsSync(),
          isTrue,
        );
        expect(
          File(p.join(ordersFeatureDir.path, 'presentation', 'cubit',
                  'orders_cubit.dart'))
              .existsSync(),
          isTrue,
        );

        final routesFile =
            File(p.join(projectDir.path, 'lib', 'routes', 'app_routes.dart'));
        final routerFile =
            File(p.join(projectDir.path, 'lib', 'routes', 'app_router.dart'));
        final slFile = File(
          p.join(projectDir.path, 'lib', 'app', 'di', 'service_locator.dart'),
        );
        final endpointsFile = File(
          p.join(
            projectDir.path,
            'lib',
            'common',
            'resources',
            'network_resources',
            'api_endpoints.dart',
          ),
        );

        for (final file in [routesFile, routerFile, slFile, endpointsFile]) {
          final content = file.readAsStringSync();
          expect(
            content,
            contains('// [CLEANFORGE:orders:START]'),
            reason: 'Expected start marker in ${file.path}',
          );
          expect(
            content,
            contains('// [CLEANFORGE:orders:END]'),
            reason: 'Expected end marker in ${file.path}',
          );
        }

        // 5. Run cleanforge remove orders --force
        final removeCode = await runner.run(['remove', featureName, '--force']);
        expect(removeCode, equals(ExitCode.success.code));

        // 6. Assert feature directory deleted and all markers/registrations stripped
        expect(ordersFeatureDir.existsSync(), isFalse);

        final strippedRoutes = routesFile.readAsStringSync();
        expect(strippedRoutes, isNot(contains('CLEANFORGE:orders')));
        expect(strippedRoutes, isNot(contains('/orders')));
        expect(strippedRoutes, contains("static const home = '/home';"));

        final strippedRouter = routerFile.readAsStringSync();
        expect(strippedRouter, isNot(contains('CLEANFORGE:orders')));
        expect(strippedRouter, isNot(contains('OrdersPage')));
        expect(strippedRouter, contains('HomePage()'));

        final strippedSl = slFile.readAsStringSync();
        expect(strippedSl, isNot(contains('CLEANFORGE:orders')));
        expect(strippedSl, isNot(contains('OrdersCubit')));
        expect(strippedSl, contains('HomeCubit'));

        final strippedEndpoints = endpointsFile.readAsStringSync();
        expect(strippedEndpoints, isNot(contains('CLEANFORGE:orders')));
        expect(strippedEndpoints, isNot(contains('ordersDataEndPointById')));
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );

    test(
      'create (--org com.acme --preset production --no-interactive) persists org '
      'and remove home --force removes starter home feature cleanly',
      () async {
        const projectName = 'my_app';
        final projectDir = Directory(p.join(tempDir.path, projectName));

        final hasFlutter = await _hasFlutterCli();
        if (!hasFlutter) {
          projectDir.createSync(recursive: true);
        }

        Directory.current = tempDir;
        final createCode = await runner.run([
          'create',
          projectName,
          '--org',
          'com.acme',
          '--preset',
          'production',
          if (!hasFlutter) '--yes',
          '--no-interactive',
        ]);
        expect(createCode, equals(ExitCode.success.code));

        final yamlFile = File(p.join(projectDir.path, 'cleanforge.yaml'));
        expect(yamlFile.existsSync(), isTrue);
        expect(yamlFile.readAsStringSync(), contains('org: "com.acme"'));
        final loadedConfig = CleanforgeConfig.fromYamlFile(yamlFile);
        expect(loadedConfig.org, equals('com.acme'));

        final homeLibDir = Directory(
          p.join(projectDir.path, 'lib', 'features', 'home'),
        );
        final homeTestDir = Directory(
          p.join(projectDir.path, 'test', 'features', 'home'),
        );
        expect(homeLibDir.existsSync(), isTrue);
        expect(homeTestDir.existsSync(), isTrue);

        Directory.current = projectDir;
        final removeCode = await runner.run(['remove', 'home', '--force']);
        expect(removeCode, equals(ExitCode.success.code));

        expect(homeLibDir.existsSync(), isFalse);
        expect(homeTestDir.existsSync(), isFalse);

        final routesFile =
            File(p.join(projectDir.path, 'lib', 'routes', 'app_routes.dart'));
        final routerFile =
            File(p.join(projectDir.path, 'lib', 'routes', 'app_router.dart'));
        final slFile = File(
          p.join(projectDir.path, 'lib', 'app', 'di', 'service_locator.dart'),
        );
        final endpointsFile = File(
          p.join(
            projectDir.path,
            'lib',
            'common',
            'resources',
            'network_resources',
            'api_endpoints.dart',
          ),
        );

        for (final file in [routesFile, routerFile, slFile, endpointsFile]) {
          final content = file.readAsStringSync();
          expect(content, isNot(contains('CLEANFORGE:home')));
        }
        expect(routesFile.readAsStringSync(), isNot(contains("'/home'")));
        expect(routerFile.readAsStringSync(), isNot(contains('HomePage')));
        expect(slFile.readAsStringSync(), isNot(contains('HomeCubit')));
        expect(
          endpointsFile.readAsStringSync(),
          isNot(contains('homeDataEndPoint')),
        );
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );
  });
}
