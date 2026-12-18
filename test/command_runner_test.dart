import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:cleanforge_cli/cleanforge_cli.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pub_updater/pub_updater.dart';
import 'package:test/test.dart';

class _MockLogger extends Mock implements Logger {}

class _MockProgress extends Mock implements Progress {}

class _MockPubUpdater extends Mock implements PubUpdater {}

void main() {
  group('CleanforgeCommandRunner', () {
    late Logger logger;
    late PubUpdater pubUpdater;
    late CleanforgeCommandRunner runner;
    late Directory originalCwd;

    setUp(() {
      originalCwd = Directory.current;
      logger = _MockLogger();
      pubUpdater = _MockPubUpdater();

      when(() => logger.info(any())).thenReturn(null);
      when(() => logger.err(any())).thenReturn(null);
      when(() => logger.detail(any())).thenReturn(null);
      when(() => logger.warn(any())).thenReturn(null);
      when(() => logger.progress(any())).thenReturn(_MockProgress());
      when(() => logger.level).thenReturn(Level.info);

      when(
        () => pubUpdater.getLatestVersion(any()),
      ).thenAnswer((_) async => packageVersion);
      when(
        () => pubUpdater.isUpToDate(
          packageName: any(named: 'packageName'),
          currentVersion: any(named: 'currentVersion'),
        ),
      ).thenAnswer((_) async => true);

      runner = CleanforgeCommandRunner(
        logger: logger,
        pubUpdater: pubUpdater,
      );
    });

    tearDown(() {
      Directory.current = originalCwd;
    });

    test('prints usage when --help is passed', () async {
      final result = await runner.run(['--help']);
      expect(result, equals(ExitCode.success.code));
      verify(() => logger.info(any(that: contains('Usage: cleanforge'))))
          .called(1);
    });

    test('prints version when --version is passed', () async {
      final result = await runner.run(['--version']);
      expect(result, equals(ExitCode.success.code));
      verify(() => logger.info(packageVersion)).called(1);
    });

    test('prints version when -v is passed', () async {
      final result = await runner.run(['-v']);
      expect(result, equals(ExitCode.success.code));
      verify(() => logger.info(packageVersion)).called(1);
    });

    test('sets logger level to verbose when --verbose is passed', () async {
      final result = await runner.run(['--verbose', '--version']);
      expect(result, equals(ExitCode.success.code));
      verify(() => logger.level = Level.verbose).called(1);
    });

    test('returns usage error when create is missing project_name', () async {
      final result = await runner.run(['create']);
      expect(result, equals(ExitCode.usage.code));
      verify(
        () => logger.err(any(that: contains('Missing required argument'))),
      ).called(1);
    });

    test('returns usage error when create has invalid project_name', () async {
      for (final invalid in ['MyApp', 'my-app', '123app', 'my app']) {
        final result = await runner.run(['create', invalid]);
        expect(result, equals(ExitCode.usage.code));
      }
      verify(
        () => logger.err(any(that: contains('Invalid project name'))),
      ).called(4);
    });

    test('returns usage error when feature is missing feature_name', () async {
      final tempDir = Directory.systemTemp.createTempSync('cleanforge_unit_');
      try {
        File('${tempDir.path}/pubspec.yaml')
            .writeAsStringSync('name: sample\n');
        Directory.current = tempDir;

        final result = await runner.run(['feature']);
        expect(result, equals(ExitCode.usage.code));
        verify(
          () => logger.err(any(that: contains('Missing required argument'))),
        ).called(1);
      } finally {
        Directory.current = originalCwd;
        tempDir.deleteSync(recursive: true);
      }
    });

    test('returns usage error when feature has invalid feature_name', () async {
      final tempDir = Directory.systemTemp.createTempSync('cleanforge_unit_');
      try {
        File('${tempDir.path}/pubspec.yaml')
            .writeAsStringSync('name: sample\n');
        Directory.current = tempDir;

        for (final invalid in ['AuthPage', 'auth-page', '1auth']) {
          final result = await runner.run(['feature', invalid]);
          expect(result, equals(ExitCode.usage.code));
        }
        verify(
          () => logger.err(any(that: contains('Invalid feature name'))),
        ).called(3);
      } finally {
        Directory.current = originalCwd;
        tempDir.deleteSync(recursive: true);
      }
    });

    test('fails fast when feature is run outside a Dart/Flutter project',
        () async {
      final tempDir = Directory.systemTemp.createTempSync('cleanforge_unit_');
      try {
        Directory.current = tempDir;

        final result = await runner.run(['feature', 'auth']);
        expect(result, equals(ExitCode.usage.code));
        verify(
          () => logger.err(any(that: contains('No pubspec.yaml found'))),
        ).called(1);
      } finally {
        Directory.current = originalCwd;
        tempDir.deleteSync(recursive: true);
      }
    });

    test('notifies when update is available and ignores pub_updater errors',
        () async {
      when(() => pubUpdater.getLatestVersion(any()))
          .thenAnswer((_) async => '9.9.9');
      when(
        () => pubUpdater.isUpToDate(
          packageName: any(named: 'packageName'),
          currentVersion: any(named: 'currentVersion'),
        ),
      ).thenAnswer((_) async => false);

      final result = await runner.run(['--help']);
      expect(result, equals(ExitCode.success.code));
      verify(
        () => logger.info(any(that: contains('Update available!'))),
      ).called(1);

      when(() => pubUpdater.getLatestVersion(any()))
          .thenThrow(Exception('offline'));
      final offlineResult = await runner.run(['--help']);
      expect(offlineResult, equals(ExitCode.success.code));
    });

    test('remove fails when run outside a Dart/Flutter project', () async {
      final tempDir = Directory.systemTemp.createTempSync('cleanforge_unit_');
      try {
        Directory.current = tempDir;
        final result = await runner.run(['remove', 'orders', '--force']);
        expect(result, equals(ExitCode.usage.code));
        verify(
          () => logger.err(any(that: contains('No pubspec.yaml found'))),
        ).called(1);
      } finally {
        Directory.current = originalCwd;
        tempDir.deleteSync(recursive: true);
      }
    });

    test('remove fails when feature_name is missing or does not exist',
        () async {
      final tempDir = Directory.systemTemp.createTempSync('cleanforge_unit_');
      try {
        File('${tempDir.path}/pubspec.yaml')
            .writeAsStringSync('name: sample\n');
        Directory.current = tempDir;

        final missingArg = await runner.run(['remove']);
        expect(missingArg, equals(ExitCode.usage.code));

        final missingFeat = await runner.run(['remove', 'orders', '--force']);
        expect(missingFeat, equals(ExitCode.usage.code));
        verify(
          () => logger.err(any(that: contains('not found'))),
        ).called(1);
      } finally {
        Directory.current = originalCwd;
        tempDir.deleteSync(recursive: true);
      }
    });

    test('remove asks confirmation unless --force is passed and cancels on no',
        () async {
      final tempDir = Directory.systemTemp.createTempSync('cleanforge_unit_');
      try {
        File('${tempDir.path}/pubspec.yaml')
            .writeAsStringSync('name: sample\n');
        final featDir = Directory('${tempDir.path}/lib/features/orders')
          ..createSync(recursive: true);
        Directory.current = tempDir;

        when(() => logger.confirm(any())).thenReturn(false);

        final result = await runner.run(['remove', 'orders']);
        expect(result, equals(ExitCode.success.code));
        expect(featDir.existsSync(), isTrue);
        verify(
          () => logger.confirm(
            'Remove feature orders and strip its DI/route wiring?',
          ),
        ).called(1);
      } finally {
        Directory.current = originalCwd;
        tempDir.deleteSync(recursive: true);
      }
    });

    test('FlutterSdkManager maps Flutter versions to Dart SDK constraints', () {
      expect(
          FlutterSdkManager.dartSdkConstraintFor('3.50.2'), equals('^3.14.0'));
      expect(
          FlutterSdkManager.dartSdkConstraintFor('3.47.9'), equals('^3.13.0'));
      expect(
          FlutterSdkManager.dartSdkConstraintFor('3.44.9'), equals('^3.12.0'));
      expect(
          FlutterSdkManager.dartSdkConstraintFor('system'), equals('^3.12.0'));
    });

    test('CreateCommand rejects removed get_router option', () async {
      final localRunner = CleanforgeCommandRunner(
        logger: logger,
        pubUpdater: pubUpdater,
      );

      final exitCode = await localRunner.run([
        'create',
        'warn_app',
        '--state',
        'cubit',
        '--router',
        'get_router',
        '--no-interactive',
      ]);
      expect(exitCode, equals(ExitCode.usage.code));
    });

    test('CreateCommand validates target platforms', () async {
      final localRunner = CleanforgeCommandRunner(
        logger: logger,
        pubUpdater: pubUpdater,
      );

      final exitCode = await localRunner.run([
        'create',
        'platform_app',
        '--platforms',
        'ios,watchos',
        '--no-interactive',
      ]);

      expect(exitCode, equals(ExitCode.usage.code));
      verify(() => logger.err(any(that: contains('Invalid platforms'))))
          .called(1);
    });

    test('CreateCommand prompts for platforms with iOS and Android selected',
        () async {
      when(
        () => logger.chooseAny<String>(
          'Choose target platforms (press space to select and enter to confirm):',
          choices: any(named: 'choices'),
          defaultValues: any(named: 'defaultValues'),
        ),
      ).thenReturn([]);

      final createCommand = CreateCommand(
        logger: logger,
        isInteractiveTerminal: () => true,
      );
      final localRunner = CommandRunner<int>('cleanforge', 'test')
        ..addCommand(createCommand);
      final exitCode = await localRunner.run(['create', 'platform_app']);

      expect(exitCode, equals(ExitCode.usage.code));
      verify(
        () => logger.chooseAny<String>(
          'Choose target platforms (press space to select and enter to confirm):',
          choices: ['ios', 'android', 'web', 'macos', 'windows', 'linux'],
          defaultValues: ['ios', 'android'],
        ),
      ).called(1);
    });

    test('CreateCommand refuses a name collision in non-interactive mode',
        () async {
      final tempDir =
          Directory.systemTemp.createTempSync('cleanforge_collision_');
      try {
        Directory.current = tempDir;
        final existingDir = Directory('${tempDir.path}/existing_app')
          ..createSync();

        final createCommand = CreateCommand(
          logger: logger,
          isInteractiveTerminal: () => false,
        );
        final localRunner = CommandRunner<int>('cleanforge', 'test')
          ..addCommand(createCommand);

        final exitCode = await localRunner.run([
          'create',
          'existing_app',
          '--no-interactive',
        ]);

        expect(exitCode, equals(ExitCode.usage.code));
        expect(existingDir.listSync(), isEmpty);
        verify(
          () => logger.err(any(that: contains('already exists'))),
        ).called(1);
      } finally {
        Directory.current = originalCwd;
        tempDir.deleteSync(recursive: true);
      }
    });

    test('CreateCommand lets the user change a colliding project name',
        () async {
      final tempDir = Directory.systemTemp.createTempSync('cleanforge_rename_');
      try {
        Directory.current = tempDir;
        final existingDir = Directory('${tempDir.path}/existing_app')
          ..createSync();
        final alternateDir = Directory('${tempDir.path}/alternate_app')
          ..createSync();

        var promptCount = 0;
        when(
          () => logger.chooseOne<String>(
            any(),
            choices: any(named: 'choices'),
            defaultValue: any(named: 'defaultValue'),
          ),
        ).thenAnswer(
          (_) => promptCount++ == 0 ? 'change project name' : 'cancel',
        );
        when(
          () => logger.prompt('Enter a different project name:'),
        ).thenReturn('alternate_app');

        final createCommand = CreateCommand(
          logger: logger,
          isInteractiveTerminal: () => true,
        );
        final localRunner = CommandRunner<int>('cleanforge', 'test')
          ..addCommand(createCommand);
        final exitCode = await localRunner.run([
          'create',
          'existing_app',
          '--no-interactive',
        ]);

        expect(exitCode, equals(ExitCode.success.code));
        expect(existingDir.listSync(), isEmpty);
        expect(alternateDir.listSync(), isEmpty);
        verify(
          () => logger.prompt('Enter a different project name:'),
        ).called(1);
        verify(
          () => logger.chooseOne<String>(
            any(),
            choices: any(named: 'choices'),
            defaultValue: any(named: 'defaultValue'),
          ),
        ).called(2);
      } finally {
        Directory.current = originalCwd;
        tempDir.deleteSync(recursive: true);
      }
    });

    test(
        'CreateCommand interactive wizard prompts all setup questions sequentially',
        () async {
      final tempDir = Directory.systemTemp.createTempSync('cleanforge_wiz_');
      try {
        Directory.current = tempDir;
        Directory('${tempDir.path}/wiz_app').createSync();

        when(
          () => logger.chooseOne<String>(
            'Project folder "wiz_app" already exists. '
            'What would you like to do?',
            choices: any(named: 'choices'),
            defaultValue: any(named: 'defaultValue'),
          ),
        ).thenReturn('continue and override');
        when(
          () => logger.chooseAny<String>(
            'Choose target platforms (press space to select and enter to confirm):',
            choices: any(named: 'choices'),
            defaultValues: any(named: 'defaultValues'),
          ),
        ).thenReturn(['ios', 'android']);
        when(
          () => logger.prompt(
            'Organization (e.g. com.example):',
            defaultValue: 'com.example',
          ),
        ).thenReturn('com.acme');
        when(
          () => logger.chooseOne<String>(
            'Flutter SDK version:',
            choices: any(named: 'choices'),
            defaultValue: any(named: 'defaultValue'),
          ),
        ).thenReturn('3.47.9');
        when(
          () => logger.chooseOne<String>(
            'State management:',
            choices: any(named: 'choices'),
            defaultValue: any(named: 'defaultValue'),
          ),
        ).thenReturn('bloc');
        when(
          () => logger.chooseOne<String>(
            'Routing:',
            choices: any(named: 'choices'),
            defaultValue: any(named: 'defaultValue'),
          ),
        ).thenReturn('auto_route');
        when(
          () => logger.chooseOne<String>(
            'HTTP client:',
            choices: any(named: 'choices'),
            defaultValue: any(named: 'defaultValue'),
          ),
        ).thenReturn('http');
        when(
          () => logger.chooseOne<String>(
            'Serialization:',
            choices: any(named: 'choices'),
            defaultValue: any(named: 'defaultValue'),
          ),
        ).thenReturn('freezed');
        when(
          () => logger.chooseOne<String>(
            'Local storage:',
            choices: any(named: 'choices'),
            defaultValue: any(named: 'defaultValue'),
          ),
        ).thenReturn('hive_ce');
        when(
          () => logger.chooseOne<String>(
            'Error handling:',
            choices: any(named: 'choices'),
            defaultValue: any(named: 'defaultValue'),
          ),
        ).thenReturn('fpdart');
        when(
          () => logger.confirm(
            'Use lean domain layer without UseCase classes? (Default: No)',
            defaultValue: any(named: 'defaultValue'),
          ),
        ).thenReturn(true);

        final wizardCmd = CreateCommand(
          logger: logger,
          isInteractiveTerminal: () => true,
          fvmChecker: () async => true,
        );
        final customRunner = CommandRunner<int>('cleanforge', 'test')
          ..addCommand(wizardCmd);
        final exitCode = await customRunner.run(['create', 'wiz_app']);
        expect(exitCode, equals(ExitCode.success.code));

        verify(() => logger.info(any(that: contains('fvm flutter is active'))))
            .called(1);
        verify(
          () => logger.chooseAny<String>(
            'Choose target platforms (press space to select and enter to confirm):',
            choices: ['ios', 'android', 'web', 'macos', 'windows', 'linux'],
            defaultValues: ['ios', 'android'],
          ),
        ).called(1);

        final config = CleanforgeConfig.fromYamlFile(
          File('${tempDir.path}/wiz_app/cleanforge.yaml'),
        );
        verify(
          () => logger.prompt(
            'Organization (e.g. com.example):',
            defaultValue: 'com.example',
          ),
        ).called(1);
        expect(config.org, equals('com.acme'));
        expect(config.flutterVersion, equals('3.47.9'));
        expect(config.state, equals('bloc'));
        expect(config.router, equals('auto_route'));
        expect(config.http, equals('http'));
        expect(config.serialization, equals('freezed'));
        expect(config.localStorage, equals('hive_ce'));
        expect(config.errorHandling, equals('fpdart'));
        expect(config.leanDomain, isTrue);
      } finally {
        Directory.current = originalCwd;
        tempDir.deleteSync(recursive: true);
      }
    }, timeout: const Timeout(Duration(minutes: 2)));

    test(
        'CreateCommand prompts for organization with presets unless non-interactive',
        () async {
      final tempDir =
          Directory.systemTemp.createTempSync('cleanforge_preset_org_');
      try {
        Directory.current = tempDir;
        Directory('${tempDir.path}/interactive_preset_app').createSync();
        Directory('${tempDir.path}/non_interactive_preset_app').createSync();

        when(
          () => logger.prompt(
            'Organization (e.g. com.example):',
            defaultValue: 'com.example',
          ),
        ).thenReturn('com.acme');

        final createCommand = CreateCommand(
          logger: logger,
          isInteractiveTerminal: () => true,
          fvmChecker: () async => true,
        );
        final localRunner = CommandRunner<int>('cleanforge', 'test')
          ..addCommand(createCommand);

        final interactiveExitCode = await localRunner.run([
          'create',
          'interactive_preset_app',
          '--preset',
          'rapid',
          '--platforms',
          'ios',
          '--flutter-version',
          'system',
          '--no-ai-rules',
          '--yes',
        ]);
        expect(interactiveExitCode, equals(ExitCode.success.code));

        final nonInteractiveExitCode = await localRunner.run([
          'create',
          'non_interactive_preset_app',
          '--preset',
          'rapid',
          '--platforms',
          'ios',
          '--flutter-version',
          'system',
          '--no-ai-rules',
          '--yes',
          '--no-interactive',
        ]);
        expect(nonInteractiveExitCode, equals(ExitCode.success.code));

        final interactiveConfig = CleanforgeConfig.fromYamlFile(
          File('${tempDir.path}/interactive_preset_app/cleanforge.yaml'),
        );
        final nonInteractiveConfig = CleanforgeConfig.fromYamlFile(
          File('${tempDir.path}/non_interactive_preset_app/cleanforge.yaml'),
        );
        expect(interactiveConfig.org, equals('com.acme'));
        expect(nonInteractiveConfig.org, equals(CleanforgeConfig.defaultOrg));
        verify(
          () => logger.prompt(
            'Organization (e.g. com.example):',
            defaultValue: 'com.example',
          ),
        ).called(1);
      } finally {
        Directory.current = originalCwd;
        tempDir.deleteSync(recursive: true);
      }
    }, timeout: const Timeout(Duration(minutes: 2)));

    test('CreateCommand rejects invalid --org value', () async {
      final createCommand = CreateCommand(
        logger: logger,
        isInteractiveTerminal: () => false,
      );
      final localRunner = CommandRunner<int>('cleanforge', 'test')
        ..addCommand(createCommand);

      final exitCode = await localRunner.run([
        'create',
        'bad_org_app',
        '--org',
        'invalidorg',
        '--no-interactive',
      ]);

      expect(exitCode, equals(ExitCode.usage.code));
      verify(
        () => logger.err(any(that: contains('Invalid organization'))),
      ).called(1);
    });
  });
}
