import 'dart:convert';
import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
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
  group('Phase 5 AI guardrails integration test', () {
    late Directory originalCwd;
    late Directory tempDir;
    late CleanforgeCommandRunner runner;

    setUp(() {
      originalCwd = Directory.current;
      tempDir = Directory.systemTemp.createTempSync('cleanforge_ai_int_');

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
      'create generates AI rules by default, --no-ai-rules skips them, '
      'sync-rules --force generates them, and feature/method embed valid TODO(ai) anchors',
      () async {
        final hasFlutter = await _hasFlutterCli();

        // 1. cleanforge create ai_app --preset riverpod --no-interactive
        final aiAppDir = Directory(p.join(tempDir.path, 'ai_app'));
        if (!hasFlutter) {
          aiAppDir.createSync(recursive: true);
        }
        Directory.current = tempDir;
        expect(
          await runner.run([
            'create',
            'ai_app',
            '--preset',
            'riverpod',
            if (!hasFlutter) '--yes',
            '--no-interactive',
          ]),
          equals(ExitCode.success.code),
        );

        for (final relPath in AiRulesGenerator.ruleFileRelativePaths) {
          final file = File(p.join(aiAppDir.path, relPath));
          expect(file.existsSync(), isTrue, reason: '$relPath should exist');
          final content = file.readAsStringSync();
          expect(content, contains('riverpod'));
          expect(content, contains('freezed'));
          expect(content, contains('go_router'));
        }

        for (final relPath in McpConfigInstaller.workspaceConfigRelativePaths) {
          final file = File(p.join(aiAppDir.path, relPath));
          expect(file.existsSync(), isTrue, reason: '$relPath should exist');
          final json =
              jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
          final servers = json['mcpServers'] as Map<String, dynamic>;
          expect(servers['cleanforge'], isA<Map<String, dynamic>>());
        }

        // 2. cleanforge create plain_app --preset production --no-ai-rules --no-interactive
        final plainAppDir = Directory(p.join(tempDir.path, 'plain_app'));
        if (!hasFlutter) {
          plainAppDir.createSync(recursive: true);
        }
        Directory.current = tempDir;
        expect(
          await runner.run([
            'create',
            'plain_app',
            '--preset',
            'production',
            '--no-ai-rules',
            if (!hasFlutter) '--yes',
            '--no-interactive',
          ]),
          equals(ExitCode.success.code),
        );

        for (final relPath in AiRulesGenerator.ruleFileRelativePaths) {
          final file = File(p.join(plainAppDir.path, relPath));
          expect(file.existsSync(), isFalse,
              reason: '$relPath should not exist');
        }
        for (final relPath in McpConfigInstaller.workspaceConfigRelativePaths) {
          final file = File(p.join(plainAppDir.path, relPath));
          expect(file.existsSync(), isFalse,
              reason: '$relPath should not exist');
        }

        // 3. cleanforge sync-rules --force inside plain_app
        Directory.current = plainAppDir;
        expect(
          await runner.run(['sync-rules', '--force']),
          equals(ExitCode.success.code),
        );

        for (final relPath in AiRulesGenerator.ruleFileRelativePaths) {
          final file = File(p.join(plainAppDir.path, relPath));
          expect(file.existsSync(), isTrue,
              reason: '$relPath should be synced');
          final content = file.readAsStringSync();
          expect(content, contains('cubit'));
          expect(content, contains('dart3'));
          expect(content, contains('go_router'));
        }
        for (final relPath in McpConfigInstaller.workspaceConfigRelativePaths) {
          final file = File(p.join(plainAppDir.path, relPath));
          expect(file.existsSync(), isTrue,
              reason: '$relPath should be synced');
        }

        // 4. cleanforge feature catalog && cleanforge method catalog fetchItems --return "List<Item>"
        expect(
          await runner.run(['feature', 'catalog']),
          equals(ExitCode.success.code),
        );
        expect(
          await runner.run([
            'method',
            'catalog',
            'fetchItems',
            '--return',
            'List<Item>',
            '--endpoint',
            '/catalog/items',
          ]),
          equals(ExitCode.success.code),
        );

        final apiEndpointsFile = File(
          p.join(
            plainAppDir.path,
            'lib',
            'common',
            'resources',
            'network_resources',
            'api_endpoints.dart',
          ),
        );
        expect(apiEndpointsFile.existsSync(), isTrue);
        expect(
          apiEndpointsFile.readAsStringSync(),
          contains(
            "static const String fetchItemsEndPoint = '/catalog/items';",
          ),
        );

        final featureFiles = <String>[
          'lib/features/catalog/domain/entities/catalog_entity.dart',
          'lib/features/catalog/data/models/catalog_model.dart',
          'lib/features/catalog/data/datasources/remote/catalog_remote_datasource.dart',
          'lib/features/catalog/data/datasources/local/catalog_local_datasource.dart',
          'lib/features/catalog/presentation/pages/catalog_page.dart',
          'test/features/catalog/catalog_cubit_test.dart',
        ];

        for (final relPath in featureFiles) {
          final file = File(p.join(plainAppDir.path, relPath));
          expect(file.existsSync(), isTrue, reason: '$relPath should exist');
          final content = file.readAsStringSync();
          expect(
            content,
            contains('// TODO(ai):'),
            reason: '$relPath should contain // TODO(ai): anchor',
          );
          final parsed = parseString(
            content: content,
            throwIfDiagnostics: false,
          );
          expect(
            parsed.errors,
            isEmpty,
            reason: '$relPath should have zero Dart syntax errors',
          );
        }
      },
    );

    test(
      'cleanforge mcp install and --client vscode work end-to-end via CleanforgeCommandRunner',
      () async {
        final projectDir = Directory(p.join(tempDir.path, 'mcp_install_app'))
          ..createSync(recursive: true);
        File(p.join(projectDir.path, 'pubspec.yaml'))
            .writeAsStringSync('name: mcp_install_app\n');

        // Outside a project without --global fails with usage exit code.
        Directory.current = tempDir;
        expect(
          await runner.run(['mcp', 'install']),
          equals(ExitCode.usage.code),
        );

        // Inside project root: cleanforge mcp install
        Directory.current = projectDir;
        expect(
          await runner.run(['mcp', 'install']),
          equals(ExitCode.success.code),
        );
        for (final relPath in McpConfigInstaller.workspaceConfigRelativePaths) {
          expect(
            File(p.join(projectDir.path, relPath)).existsSync(),
            isTrue,
            reason: '$relPath should be created by mcp install',
          );
        }

        // Target vscode explicitly: cleanforge mcp install --client vscode
        expect(
          await runner.run(['mcp', 'install', '--client', 'vscode']),
          equals(ExitCode.success.code),
        );
        final vscodeFile = File(p.join(projectDir.path, '.vscode/mcp.json'));
        expect(vscodeFile.existsSync(), isTrue);
        final vscodeJson =
            jsonDecode(vscodeFile.readAsStringSync()) as Map<String, dynamic>;
        final servers = vscodeJson['servers'] as Map<String, dynamic>;
        final entry = servers['cleanforge'] as Map<String, dynamic>;
        expect(entry['type'], equals('stdio'));
        expect(
          entry['args'],
          equals(
            Platform.isWindows
                ? const <String>['/c', 'cleanforge', 'mcp']
                : const <String>['mcp'],
          ),
        );
      },
    );
  });
}
