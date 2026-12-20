import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cleanforge_cli/cleanforge_cli.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:mocktail/mocktail.dart';
import 'package:path/path.dart' as p;
import 'package:pub_updater/pub_updater.dart';
import 'package:test/test.dart';

class _MockLogger extends Mock implements Logger {}

class _MockProgress extends Mock implements Progress {}

class _MockPubUpdater extends Mock implements PubUpdater {}

void main() {
  group('McpServer', () {
    late StreamController<List<int>> inputController;
    late StreamController<List<int>> outputController;
    late IOSink outputSink;
    late List<String> rawOutputLines;
    late StreamSubscription<String> outputSub;
    late Completer<void> nextLineCompleter;
    late Directory originalCwd;

    setUp(() {
      originalCwd = Directory.current;
      inputController = StreamController<List<int>>();
      outputController = StreamController<List<int>>();
      outputSink = IOSink(outputController.sink);
      rawOutputLines = <String>[];
      nextLineCompleter = Completer<void>();

      outputSub = outputController.stream
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .listen((line) {
        rawOutputLines.add(line);
        if (!nextLineCompleter.isCompleted) {
          nextLineCompleter.complete();
        }
      });
    });

    tearDown(() async {
      Directory.current = originalCwd;
      await outputSub.cancel();
      await outputSink.close();
      if (!inputController.isClosed) {
        await inputController.close();
      }
    });

    Future<Map<String, dynamic>> sendRequest(
      Map<String, dynamic> request,
    ) async {
      nextLineCompleter = Completer<void>();
      inputController.add(utf8.encode('${jsonEncode(request)}\n'));
      await nextLineCompleter.future.timeout(const Duration(minutes: 3));
      final line = rawOutputLines.last;
      final decoded = jsonDecode(line);
      expect(decoded, isA<Map<String, dynamic>>());
      return decoded as Map<String, dynamic>;
    }

    test('handles initialization and deferred tool discovery', () async {
      final server = McpServer(
        input: inputController.stream,
        output: outputSink,
      );
      final serverFuture = server.serve();

      final initRes = await sendRequest(<String, dynamic>{
        'jsonrpc': '2.0',
        'id': 1,
        'method': 'initialize',
        'params': <String, dynamic>{
          'protocolVersion': McpServer.protocolVersion,
          'capabilities': <String, dynamic>{},
          'clientInfo': <String, dynamic>{
            'name': 'test-client',
            'version': '1.0.0',
          },
        },
      });
      final initResult = initRes['result'] as Map<String, dynamic>;
      expect(initResult['protocolVersion'], McpServer.protocolVersion);

      final listRes = await sendRequest(<String, dynamic>{
        'jsonrpc': '2.0',
        'id': 2,
        'method': 'tools/list',
      });
      final tools =
          (listRes['result'] as Map<String, dynamic>)['tools'] as List<dynamic>;
      expect(
        tools.map((tool) => (tool as Map<String, dynamic>)['name']),
        contains('inspect_architecture'),
      );

      await inputController.close();
      await serverFuture;
    });

    test(
      'handles JSON-RPC lifecycle and end-to-end CleanForge tool execution',
      () async {
        final server = McpServer(
          input: inputController.stream,
          output: outputSink,
        );
        final serverFuture = server.serve();

        final tempDir = Directory.systemTemp.createTempSync('cleanforge_mcp_');
        try {
          // 1. initialize
          final initRes = await sendRequest(<String, dynamic>{
            'jsonrpc': '2.0',
            'id': 1,
            'method': 'initialize',
            'params': <String, dynamic>{
              'protocolVersion': McpServer.protocolVersion,
              'capabilities': <String, dynamic>{},
              'clientInfo': <String, dynamic>{
                'name': 'test-client',
                'version': '1.0.0',
              },
            },
          });
          expect(initRes['id'], equals(1));
          final initResult = initRes['result'] as Map<String, dynamic>;
          expect(
            initResult['protocolVersion'],
            equals(McpServer.protocolVersion),
          );
          expect(initResult['capabilities'], contains('tools'));
          final serverInfo = initResult['serverInfo'] as Map<String, dynamic>;
          expect(serverInfo['name'], equals('cleanforge_cli'));
          expect(serverInfo['version'], equals(packageVersion));

          // 2. notifications/initialized (must not emit any response)
          final countBeforeNotif = rawOutputLines.length;
          inputController.add(
            utf8.encode(
              '${jsonEncode(<String, dynamic>{
                    'jsonrpc': '2.0',
                    'method': 'notifications/initialized'
                  })}\n',
            ),
          );
          await Future<void>.delayed(const Duration(milliseconds: 50));
          expect(rawOutputLines.length, equals(countBeforeNotif));

          // 3. ping
          final pingRes = await sendRequest(<String, dynamic>{
            'jsonrpc': '2.0',
            'id': 2,
            'method': 'ping',
          });
          expect(pingRes['result'], equals(const <String, dynamic>{}));

          // 4. tools/list
          final listRes = await sendRequest(<String, dynamic>{
            'jsonrpc': '2.0',
            'id': 3,
            'method': 'tools/list',
          });
          final tools = (listRes['result'] as Map<String, dynamic>)['tools']
              as List<dynamic>;
          final toolNames = tools
              .map((t) => (t as Map<String, dynamic>)['name'] as String)
              .toList();
          expect(
            toolNames,
            containsAll(<String>[
              'inspect_architecture',
              'create_project',
              'generate_feature',
              'add_method',
              'remove_feature',
            ]),
          );
          for (final tool in tools) {
            final schema = (tool as Map<String, dynamic>)['inputSchema'] as Map;
            expect(schema['type'], equals('object'));
          }

          // 5. create_project (pre-create folder if flutter CLI is unavailable)
          final hasFlutter = await () async {
            try {
              final res = await Process.run(
                'flutter',
                <String>['--version'],
                runInShell: true,
              );
              return res.exitCode == 0;
            } catch (_) {
              return false;
            }
          }();
          if (!hasFlutter) {
            Directory(p.join(tempDir.path, 'mcp_demo'))
                .createSync(recursive: true);
          }
          final createRes = await sendRequest(<String, dynamic>{
            'jsonrpc': '2.0',
            'id': 4,
            'method': 'tools/call',
            'params': <String, dynamic>{
              'name': 'create_project',
              'arguments': <String, dynamic>{
                'project_name': 'mcp_demo',
                'target_directory': tempDir.path,
                'preset': 'production',
              },
            },
          });
          final createResult = createRes['result'] as Map<String, dynamic>;
          expect(createResult['isError'], isFalse);
          final projectPath = p.join(tempDir.path, 'mcp_demo');
          expect(
            File(p.join(projectPath, 'cleanforge.yaml')).existsSync(),
            isTrue,
          );
          expect(File(p.join(projectPath, 'CLAUDE.md')).existsSync(), isTrue);

          // 6. inspect_architecture
          final inspectRes = await sendRequest(<String, dynamic>{
            'jsonrpc': '2.0',
            'id': 5,
            'method': 'tools/call',
            'params': <String, dynamic>{
              'name': 'inspect_architecture',
              'arguments': <String, dynamic>{
                'project_path': projectPath,
              },
            },
          });
          final inspectResult = inspectRes['result'] as Map<String, dynamic>;
          expect(inspectResult['isError'], isFalse);
          final inspectText = ((inspectResult['content'] as List).first
              as Map<String, dynamic>)['text'] as String;
          final inspectJson = jsonDecode(inspectText) as Map<String, dynamic>;
          expect(inspectJson['package_name'], equals('mcp_demo'));
          expect(inspectJson['has_cleanforge_yaml'], isTrue);
          expect(inspectJson['features'], contains('home'));
          expect(
            (inspectJson['ai_rules'] as Map<String, dynamic>)['CLAUDE.md'],
            isTrue,
          );

          // 7. generate_feature
          final featRes = await sendRequest(<String, dynamic>{
            'jsonrpc': '2.0',
            'id': 6,
            'method': 'tools/call',
            'params': <String, dynamic>{
              'name': 'generate_feature',
              'arguments': <String, dynamic>{
                'project_path': projectPath,
                'feature_name': 'orders',
              },
            },
          });
          final featResult = featRes['result'] as Map<String, dynamic>;
          expect(featResult['isError'], isFalse);
          expect(
            Directory(p.join(projectPath, 'lib', 'features', 'orders'))
                .existsSync(),
            isTrue,
          );
          expect(
            Directory(p.join(projectPath, 'test', 'features', 'orders'))
                .existsSync(),
            isTrue,
          );

          // 8. add_method
          final methodRes = await sendRequest(<String, dynamic>{
            'jsonrpc': '2.0',
            'id': 7,
            'method': 'tools/call',
            'params': <String, dynamic>{
              'name': 'add_method',
              'arguments': <String, dynamic>{
                'project_path': projectPath,
                'feature_name': 'orders',
                'method_name': 'getOrders',
                'return_type': 'List<Orders>',
                'params': 'int page',
                'http_verb': 'get',
              },
            },
          });
          final methodResult = methodRes['result'] as Map<String, dynamic>;
          expect(methodResult['isError'], isFalse);
          expect(
            File(
              p.join(
                projectPath,
                'lib',
                'features',
                'orders',
                'domain',
                'usecases',
                'get_orders_usecase.dart',
              ),
            ).existsSync(),
            isTrue,
          );
          final cubitContent = File(
            p.join(
              projectPath,
              'lib',
              'features',
              'orders',
              'presentation',
              'cubit',
              'orders_cubit.dart',
            ),
          ).readAsStringSync();
          expect(cubitContent, contains('getOrders'));

          // 9. remove_feature
          final removeRes = await sendRequest(<String, dynamic>{
            'jsonrpc': '2.0',
            'id': 8,
            'method': 'tools/call',
            'params': <String, dynamic>{
              'name': 'remove_feature',
              'arguments': <String, dynamic>{
                'project_path': projectPath,
                'feature_name': 'orders',
              },
            },
          });
          final removeResult = removeRes['result'] as Map<String, dynamic>;
          expect(removeResult['isError'], isFalse);
          expect(
            Directory(p.join(projectPath, 'lib', 'features', 'orders'))
                .existsSync(),
            isFalse,
          );
          expect(
            Directory(p.join(projectPath, 'test', 'features', 'orders'))
                .existsSync(),
            isFalse,
          );
          final routesContent = File(
            p.join(projectPath, 'lib', 'routes', 'app_routes.dart'),
          ).readAsStringSync();
          expect(
            routesContent,
            isNot(contains('// [CLEANFORGE:orders:START]')),
          );

          // Verify zero stray non-JSON lines were emitted on output.
          for (final line in rawOutputLines) {
            final parsed = jsonDecode(line);
            expect(parsed, isA<Map<String, dynamic>>());
            expect((parsed as Map<String, dynamic>)['jsonrpc'], equals('2.0'));
          }

          await inputController.close();
          await serverFuture;
        } finally {
          Directory.current = originalCwd;
          if (!inputController.isClosed) {
            await inputController.close();
          }
          await serverFuture;
          if (tempDir.existsSync()) {
            tempDir.deleteSync(recursive: true);
          }
        }
      },
      timeout: const Timeout(Duration(minutes: 3)),
    );
  });

  group('UpdateCommand', () {
    late Logger logger;
    late Progress progress;
    late PubUpdater pubUpdater;
    late CleanforgeCommandRunner runner;

    setUp(() {
      logger = _MockLogger();
      progress = _MockProgress();
      pubUpdater = _MockPubUpdater();

      when(() => logger.info(any())).thenReturn(null);
      when(() => logger.err(any())).thenReturn(null);
      when(() => logger.detail(any())).thenReturn(null);
      when(() => logger.progress(any())).thenReturn(progress);
      when(() => progress.complete(any())).thenReturn(null);
      when(() => progress.update(any())).thenReturn(null);
      when(() => progress.fail(any())).thenReturn(null);

      runner = CleanforgeCommandRunner(
        logger: logger,
        pubUpdater: pubUpdater,
      );
    });

    test('reports already up to date when latest version matches', () async {
      when(
        () => pubUpdater.isUpToDate(
          packageName: packageName,
          currentVersion: packageVersion,
        ),
      ).thenAnswer((_) async => true);

      final exitCode = await runner.run(<String>['update']);
      expect(exitCode, equals(ExitCode.success.code));
      verify(
        () => progress.complete(
          any(that: contains('already at the latest version')),
        ),
      ).called(1);
    });

    test('updates when a newer version is available', () async {
      when(
        () => pubUpdater.isUpToDate(
          packageName: packageName,
          currentVersion: packageVersion,
        ),
      ).thenAnswer((_) async => false);
      when(() => pubUpdater.update(packageName: packageName)).thenAnswer(
        (_) async => ProcessResult(0, 0, '', ''),
      );

      final exitCode = await runner.run(<String>['update']);
      expect(exitCode, equals(ExitCode.success.code));
      verify(() => pubUpdater.update(packageName: packageName)).called(1);
      verify(
        () => progress.complete(any(that: contains('Successfully updated'))),
      ).called(1);
    });

    test('handles network errors gracefully', () async {
      when(
        () => pubUpdater.isUpToDate(
          packageName: packageName,
          currentVersion: packageVersion,
        ),
      ).thenThrow(Exception('Network unreachable'));

      final exitCode = await runner.run(<String>['update']);
      expect(exitCode, equals(ExitCode.software.code));
      verify(
        () => progress.fail(any(that: contains('Failed to update'))),
      ).called(1);
      verify(() => logger.err(any(that: contains('Network unreachable'))))
          .called(1);
    });
  });
}
