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
  group('Phase 4 method evolution integration test', () {
    late Directory originalCwd;
    late Directory tempDir;
    late CleanforgeCommandRunner runner;

    setUp(() {
      originalCwd = Directory.current;
      tempDir = Directory.systemTemp.createTempSync('cleanforge_method_');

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
      'strict cubit: --dry-run makes zero disk changes, then live execution '
      'updates DataSource, Repository, UseCase, DI, Cubit/State, and Test',
      () async {
        const projectName = 'cubit_app';
        final projectDir = Directory(p.join(tempDir.path, projectName));
        final hasFlutter = await _hasFlutterCli();
        if (!hasFlutter) {
          projectDir.createSync(recursive: true);
        }

        Directory.current = tempDir;
        expect(
          await runner.run([
            'create',
            projectName,
            '--preset',
            'production',
            if (!hasFlutter) '--yes',
            '--no-interactive',
          ]),
          equals(ExitCode.success.code),
        );

        Directory.current = projectDir;
        expect(
          await runner.run(['feature', 'orders']),
          equals(ExitCode.success.code),
        );

        // Verify paired home & orders tests exist
        expect(
          File(p.join(projectDir.path, 'test', 'features', 'home',
                  'home_cubit_test.dart'))
              .existsSync(),
          isTrue,
        );
        expect(
          File(p.join(projectDir.path, 'test', 'features', 'orders',
                  'orders_cubit_test.dart'))
              .existsSync(),
          isTrue,
        );

        final remoteDsFile = File(
          p.join(
            projectDir.path,
            'lib',
            'features',
            'orders',
            'data',
            'datasources',
            'remote',
            'orders_remote_datasource.dart',
          ),
        );
        final beforeDs = remoteDsFile.readAsStringSync();

        // Dry run must make zero disk changes
        expect(
          await runner.run([
            'method',
            'orders',
            'getOrders',
            '--return',
            'List<Orders>',
            '--params',
            'String userId, int page',
            '--dry-run',
            '--no-interactive',
          ]),
          equals(ExitCode.success.code),
        );
        expect(remoteDsFile.readAsStringSync(), equals(beforeDs));
        expect(
          File(
            p.join(
              projectDir.path,
              'lib',
              'features',
              'orders',
              'domain',
              'usecases',
              'get_orders_usecase.dart',
            ),
          ).existsSync(),
          isFalse,
        );

        // Live execution with --endpoint containing a path variable
        expect(
          await runner.run([
            'method',
            'orders',
            'getOrders',
            '--return',
            'List<Orders>',
            '--params',
            'String userId, int page',
            '--endpoint',
            '/users/{userId}/orders',
            '--no-interactive',
          ]),
          equals(ExitCode.success.code),
        );

        final apiEndpointsFile = File(
          p.join(
            projectDir.path,
            'lib',
            'common',
            'resources',
            'network_resources',
            'api_endpoints.dart',
          ),
        );
        final apiEndpointsContent = apiEndpointsFile.readAsStringSync();
        expect(
          apiEndpointsContent,
          contains(
            "static String getOrdersEndPoint(String userId) => '/users/\$userId/orders';",
          ),
        );
        expect(
          AstCodeInjector.hasSyntaxErrors(apiEndpointsContent),
          isFalse,
        );

        final dsContent = remoteDsFile.readAsStringSync();
        expect(dsContent, contains('getOrders'));
        expect(dsContent, contains('APIEndpoints.getOrdersEndPoint(userId)'));
        expect(dsContent, contains("queryParameters: {'page': page}"));
        expect(
          AstCodeInjector.hasSyntaxErrors(dsContent),
          isFalse,
        );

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
        expect(useCaseFile.existsSync(), isTrue);
        expect(
            useCaseFile.readAsStringSync(), contains('class GetOrdersUseCase'));

        final slFile = File(
          p.join(projectDir.path, 'lib', 'app', 'di', 'service_locator.dart'),
        );
        expect(slFile.readAsStringSync(), contains('GetOrdersUseCase'));

        final cubitFile = File(
          p.join(
            projectDir.path,
            'lib',
            'features',
            'orders',
            'presentation',
            'cubit',
            'orders_cubit.dart',
          ),
        );
        expect(
            cubitFile.readAsStringSync(), contains('Future<void> getOrders'));
        expect(
          AstCodeInjector.hasSyntaxErrors(cubitFile.readAsStringSync()),
          isFalse,
        );

        final stateFile = File(
          p.join(
            projectDir.path,
            'lib',
            'features',
            'orders',
            'presentation',
            'cubit',
            'orders_state.dart',
          ),
        );
        expect(stateFile.readAsStringSync(), contains('GetOrdersLoaded'));

        final testFile = File(
          p.join(
            projectDir.path,
            'test',
            'features',
            'orders',
            'orders_cubit_test.dart',
          ),
        );
        expect(testFile.readAsStringSync(), contains("group('getOrders'"));
        expect(
          AstCodeInjector.hasSyntaxErrors(testFile.readAsStringSync()),
          isFalse,
        );

        // Duplicate method guard
        expect(
          await runner.run([
            'method',
            'orders',
            'getOrders',
            '--return',
            'List<Orders>',
            '--no-interactive',
          ]),
          equals(ExitCode.software.code),
        );
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );

    test(
      'lean bloc: omits UseCase, injects Event, constructor on<Event>, handler, and Test',
      () async {
        const projectName = 'bloc_app';
        final projectDir = Directory(p.join(tempDir.path, projectName));
        final hasFlutter = await _hasFlutterCli();
        if (!hasFlutter) {
          projectDir.createSync(recursive: true);
        }

        Directory.current = tempDir;
        expect(
          await runner.run([
            'create',
            projectName,
            '--state',
            'bloc',
            '--lean',
            if (!hasFlutter) '--yes',
            '--no-interactive',
          ]),
          equals(ExitCode.success.code),
        );

        Directory.current = projectDir;
        expect(
          await runner.run(['feature', 'orders', '--lean']),
          equals(ExitCode.success.code),
        );

        expect(
          await runner.run([
            'method',
            'orders',
            'createOrder',
            '--return',
            'Orders',
            '--params',
            'String itemId',
            '--no-interactive',
          ]),
          equals(ExitCode.success.code),
        );

        // No usecases directory in lean mode
        expect(
          Directory(
            p.join(projectDir.path, 'lib', 'features', 'orders', 'domain',
                'usecases'),
          ).existsSync(),
          isFalse,
        );

        final eventFile = File(
          p.join(
            projectDir.path,
            'lib',
            'features',
            'orders',
            'presentation',
            'bloc',
            'orders_event.dart',
          ),
        );
        expect(eventFile.readAsStringSync(), contains('CreateOrderEvent'));

        final blocFile = File(
          p.join(
            projectDir.path,
            'lib',
            'features',
            'orders',
            'presentation',
            'bloc',
            'orders_bloc.dart',
          ),
        );
        final blocContent = blocFile.readAsStringSync();
        expect(blocContent, contains('on<CreateOrderEvent>(_onCreateOrder);'));
        expect(blocContent, contains('Future<void> _onCreateOrder('));
        expect(AstCodeInjector.hasSyntaxErrors(blocContent), isFalse);

        final testFile = File(
          p.join(
            projectDir.path,
            'test',
            'features',
            'orders',
            'orders_bloc_test.dart',
          ),
        );
        expect(testFile.readAsStringSync(), contains("group('createOrder'"));
        expect(
          AstCodeInjector.hasSyntaxErrors(testFile.readAsStringSync()),
          isFalse,
        );
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );

    test(
      'feature --dry-run, --skip-existing, and --no-tests behave safely',
      () async {
        const projectName = 'safety_app';
        final projectDir = Directory(p.join(tempDir.path, projectName));
        final hasFlutter = await _hasFlutterCli();
        if (!hasFlutter) {
          projectDir.createSync(recursive: true);
        }

        Directory.current = tempDir;
        expect(
          await runner.run([
            'create',
            projectName,
            '--preset',
            'production',
            if (!hasFlutter) '--yes',
            '--no-interactive',
          ]),
          equals(ExitCode.success.code),
        );

        Directory.current = projectDir;

        // 1. feature --dry-run should not create lib/features/payments
        expect(
          await runner.run(['feature', 'payments', '--dry-run']),
          equals(ExitCode.success.code),
        );
        expect(
          Directory(p.join(projectDir.path, 'lib', 'features', 'payments'))
              .existsSync(),
          isFalse,
        );

        // 2. feature --no-tests should omit test/features/payments
        expect(
          await runner.run(['feature', 'payments', '--no-tests']),
          equals(ExitCode.success.code),
        );
        expect(
          Directory(p.join(projectDir.path, 'lib', 'features', 'payments'))
              .existsSync(),
          isTrue,
        );
        expect(
          Directory(p.join(projectDir.path, 'test', 'features', 'payments'))
              .existsSync(),
          isFalse,
        );

        // 3. feature --skip-existing should preserve customized files
        final entityFile = File(
          p.join(
            projectDir.path,
            'lib',
            'features',
            'payments',
            'domain',
            'entities',
            'payments_entity.dart',
          ),
        );
        entityFile.writeAsStringSync('// custom user edit\n');
        expect(
          await runner.run(['feature', 'payments', '--skip-existing']),
          equals(ExitCode.success.code),
        );
        expect(entityFile.readAsStringSync(), equals('// custom user edit\n'));
      },
      timeout: const Timeout(Duration(minutes: 5)),
    );
  });
}
