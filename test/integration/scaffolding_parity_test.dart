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
  group('Scaffolding parity integration test', () {
    late Directory originalCwd;
    late Directory tempDir;
    late CleanforgeCommandRunner runner;

    setUp(() {
      originalCwd = Directory.current;
      tempDir = Directory.systemTemp.createTempSync('cleanforge_parity_');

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
      'cleanforge create followed by cleanforge feature scaffolds files and '
      'auto-wires DI and routes via post_gen hooks',
      () async {
        const projectName = 'test_app';
        const featureName = 'auth';

        final projectDir = Directory(p.join(tempDir.path, projectName));
        final hasFlutter = await _hasFlutterCli();

        if (!hasFlutter) {
          projectDir.createSync(recursive: true);
        }

        Directory.current = tempDir;
        final createExitCode = await runner.run([
          'create',
          projectName,
          '--org',
          'com.example',
          '--description',
          'Integration test app',
          '--platforms',
          'ios,android,web',
          if (!hasFlutter) '--yes',
          '--no-interactive',
        ]);
        expect(createExitCode, equals(ExitCode.success.code));

        expect(
          File(p.join(projectDir.path, 'pubspec.yaml')).existsSync(),
          isTrue,
        );
        final pubspecContent =
            File(p.join(projectDir.path, 'pubspec.yaml')).readAsStringSync();
        expect(pubspecContent, contains('flutter_secure_storage: ^9.2.4'));
        final accessTokenDataSource = File(
          p.join(
            projectDir.path,
            'lib',
            'features',
            'home',
            'data',
            'datasources',
            'local',
            'home_local_datasource.dart',
          ),
        ).readAsStringSync();
        expect(
          accessTokenDataSource,
          contains('SecureStorageClient.saveAccessToken(accessToken)'),
        );
        final secureStorageClient = File(
          p.join(
            projectDir.path,
            'lib',
            'common',
            'resources',
            'secure_storage_resources',
            'secure_storage_client.dart',
          ),
        ).readAsStringSync();
        expect(secureStorageClient, contains('FlutterSecureStorage'));
        expect(
          File(p.join(projectDir.path, '.cleanforge', 'config.json'))
              .existsSync(),
          isTrue,
        );
        expect(
          File(p.join(projectDir.path, 'lib', 'routes', 'app_routes.dart'))
              .existsSync(),
          isTrue,
        );
        expect(
          File(p.join(projectDir.path, 'lib', 'routes', 'app_router.dart'))
              .existsSync(),
          isTrue,
        );
        expect(
          File(p.join(
                  projectDir.path, 'lib', 'app', 'di', 'service_locator.dart'))
              .existsSync(),
          isTrue,
        );
        if (hasFlutter) {
          expect(
            File(p.join(projectDir.path, 'web', 'index.html')).existsSync(),
            isTrue,
          );
        }

        Directory.current = projectDir;
        final featureExitCode = await runner.run(['feature', featureName]);
        expect(featureExitCode, equals(ExitCode.success.code));

        // Verify Clean Architecture feature files exist (default cubit stack).
        final expectedFeatureFiles = [
          'lib/features/auth/data/datasources/local/auth_local_datasource.dart',
          'lib/features/auth/data/datasources/remote/auth_remote_datasource.dart',
          'lib/features/auth/data/models/auth_model.dart',
          'lib/features/auth/data/models/auth_request_model.dart',
          'lib/features/auth/data/repositories/auth_repository_impl.dart',
          'lib/features/auth/domain/entities/auth_entity.dart',
          'lib/features/auth/domain/entities/auth_request_entity.dart',
          'lib/features/auth/domain/repositories/auth_repository.dart',
          'lib/features/auth/domain/usecases/auth_usecase.dart',
          'lib/features/auth/presentation/cubit/auth_cubit.dart',
          'lib/features/auth/presentation/cubit/auth_state.dart',
          'lib/features/auth/presentation/pages/auth_page.dart',
          'lib/features/auth/presentation/widgets/auth_widget.dart',
        ];
        for (final relativePath in expectedFeatureFiles) {
          expect(
            File(p.join(projectDir.path, relativePath)).existsSync(),
            isTrue,
            reason: 'Expected $relativePath to be generated',
          );
        }

        // Verify post_gen.dart injected auth route in app_routes.dart.
        final appRoutesContent =
            File(p.join(projectDir.path, 'lib', 'routes', 'app_routes.dart'))
                .readAsStringSync();
        expect(appRoutesContent, contains("static const auth = '/auth';"));

        // Verify post_gen.dart injected auth route & page in app_router.dart.
        final appRouterContent =
            File(p.join(projectDir.path, 'lib', 'routes', 'app_router.dart'))
                .readAsStringSync();
        expect(
          appRouterContent,
          contains(
            "import 'package:test_app/features/auth/presentation/pages/auth_page.dart';",
          ),
        );
        expect(appRouterContent, contains('AppRoutes.auth'));
        expect(appRouterContent, contains('AuthPage()'));

        // Verify post_gen.dart injected auth DI in service_locator.dart.
        final slContent = File(
          p.join(projectDir.path, 'lib', 'app', 'di', 'service_locator.dart'),
        ).readAsStringSync();
        expect(slContent, contains('AuthCubit'));

        // Verify post_gen.dart injected auth endpoint in api_endpoints.dart.
        final apiEndpointsContent = File(
          p.join(
            projectDir.path,
            'lib',
            'common',
            'resources',
            'network_resources',
            'api_endpoints.dart',
          ),
        ).readAsStringSync();
        expect(apiEndpointsContent, contains('authDataEndPointById'));
        expect(apiEndpointsContent, contains('/api/sample/auth/'));
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );
  });
}
