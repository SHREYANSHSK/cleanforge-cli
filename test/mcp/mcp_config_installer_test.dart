import 'dart:convert';
import 'dart:io';

import 'package:cleanforge_cli/cleanforge_cli.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  group('McpConfigInstaller', () {
    late Directory tempDir;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('cleanforge_mcp_cfg_');
    });

    tearDown(() {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    test(
      'installWorkspace creates all 4 standard workspace MCP config files with valid JSON',
      () async {
        final installer = McpConfigInstaller(
          homeDirectory: tempDir.path,
          isWindows: false,
          resolvedExecutable: '/usr/bin/dart',
          environment: const <String, String>{},
        );

        final written = await installer.installWorkspace(tempDir);
        expect(
          written,
          equals(const <String>[
            '.mcp.json',
            '.cursor/mcp.json',
            '.gemini/settings.json',
            '.agents/mcp_config.json',
          ]),
        );

        for (final relPath in McpConfigInstaller.workspaceConfigRelativePaths) {
          final file = File(p.join(tempDir.path, relPath));
          expect(file.existsSync(), isTrue, reason: '$relPath should exist');
          final json =
              jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
          final servers = json['mcpServers'] as Map<String, dynamic>;
          expect(servers['cleanforge'], isA<Map<String, dynamic>>());
          final cleanforge = servers['cleanforge'] as Map<String, dynamic>;
          expect(cleanforge['command'], equals('cleanforge'));
          expect(cleanforge['args'], equals(const <String>['mcp']));
        }

        expect(
          File(p.join(tempDir.path, '.vscode/mcp.json')).existsSync(),
          isFalse,
        );
      },
    );

    test(
      'installWorkspace preserves existing mcpServers entries and top-level settings',
      () async {
        final geminiFile = File(p.join(tempDir.path, '.gemini/settings.json'))
          ..parent.createSync(recursive: true)
          ..writeAsStringSync(
            const JsonEncoder.withIndent('  ').convert(<String, dynamic>{
              'theme': 'dark',
              'selectedAuthType': 'oauth-personal',
              'mcpServers': <String, dynamic>{
                'github': <String, dynamic>{
                  'command': 'npx',
                  'args': <String>['-y', '@modelcontextprotocol/server-github'],
                },
                'firebase': <String, dynamic>{
                  'command': 'firebase',
                  'args': <String>['experimental:mcp'],
                },
              },
            }),
          );

        final installer = McpConfigInstaller(
          homeDirectory: tempDir.path,
          isWindows: false,
          resolvedExecutable: '/usr/local/bin/cleanforge',
        );

        await installer.installWorkspace(
          tempDir,
          clients: const <McpClient>{McpClient.gemini},
        );

        final merged =
            jsonDecode(geminiFile.readAsStringSync()) as Map<String, dynamic>;
        expect(merged['theme'], equals('dark'));
        expect(merged['selectedAuthType'], equals('oauth-personal'));

        final servers = merged['mcpServers'] as Map<String, dynamic>;
        expect(servers.keys,
            containsAll(<String>['github', 'firebase', 'cleanforge']));
        expect(
          (servers['github'] as Map<String, dynamic>)['command'],
          equals('npx'),
        );
        expect(
          (servers['cleanforge'] as Map<String, dynamic>)['command'],
          equals('/usr/local/bin/cleanforge'),
        );
      },
    );

    test('resolveServerEntry formats Windows vs POSIX and native binary paths',
        () {
      // 1. Windows pub-cache shim (dart.exe)
      final winShim = McpConfigInstaller(
        isWindows: true,
        resolvedExecutable: r'C:\dart-sdk\bin\dart.exe',
        environment: const <String, String>{},
      );
      expect(
        winShim.resolveServerEntry(),
        equals(<String, dynamic>{
          'command': 'cmd',
          'args': <String>['/c', 'cleanforge', 'mcp'],
        }),
      );
      expect(
        winShim.resolveServerEntry(isVscode: true),
        equals(<String, dynamic>{
          'command': 'cmd',
          'args': <String>['/c', 'cleanforge', 'mcp'],
          'type': 'stdio',
        }),
      );

      // 2. Windows compiled native binary (cleanforge.exe)
      final winNative = McpConfigInstaller(
        isWindows: true,
        resolvedExecutable: r'C:\tools\cleanforge.exe',
      );
      expect(
        winNative.resolveServerEntry(),
        equals(<String, dynamic>{
          'command': r'C:\tools\cleanforge.exe',
          'args': <String>['mcp'],
        }),
      );

      // 3. POSIX compiled native binary (cleanforge)
      final posixNative = McpConfigInstaller(
        isWindows: false,
        resolvedExecutable: '/opt/homebrew/bin/cleanforge',
      );
      expect(
        posixNative.resolveServerEntry(isVscode: true),
        equals(<String, dynamic>{
          'command': '/opt/homebrew/bin/cleanforge',
          'args': <String>['mcp'],
          'type': 'stdio',
        }),
      );

      // 4. POSIX pub-cache fallback when cleanforge exists in $HOME/.pub-cache/bin
      final pubCacheBin = Directory(p.join(tempDir.path, '.pub-cache', 'bin'))
        ..createSync(recursive: true);
      final pubCacheExe = File(p.join(pubCacheBin.path, 'cleanforge'))
        ..writeAsStringSync('#!/bin/sh\n');
      final posixPubCache = McpConfigInstaller(
        homeDirectory: tempDir.path,
        isWindows: false,
        resolvedExecutable: '/usr/bin/dart',
        environment: <String, String>{'HOME': tempDir.path, 'PATH': ''},
      );
      expect(
        posixPubCache.resolveServerEntry(),
        equals(<String, dynamic>{
          'command': pubCacheExe.path,
          'args': <String>['mcp'],
        }),
      );
    });

    test(
      'installWorkspace writes .vscode/mcp.json with servers root key and type stdio when vscode selected',
      () async {
        final installer = McpConfigInstaller(
          homeDirectory: tempDir.path,
          isWindows: false,
          resolvedExecutable: '/usr/local/bin/cleanforge',
        );

        final written = await installer.installWorkspace(
          tempDir,
          clients: const <McpClient>{McpClient.vscode},
        );
        expect(written, equals(const <String>['.vscode/mcp.json']));

        final vscodeFile = File(p.join(tempDir.path, '.vscode/mcp.json'));
        expect(vscodeFile.existsSync(), isTrue);
        final json =
            jsonDecode(vscodeFile.readAsStringSync()) as Map<String, dynamic>;
        final servers = json['servers'] as Map<String, dynamic>;
        expect(
          servers['cleanforge'],
          equals(<String, dynamic>{
            'command': '/usr/local/bin/cleanforge',
            'args': <String>['mcp'],
            'type': 'stdio',
          }),
        );
      },
    );

    test(
        'installGlobal writes to homeDirectory targets and respects client filtering',
        () async {
      final installer = McpConfigInstaller(
        homeDirectory: tempDir.path,
        isWindows: false,
        resolvedExecutable: '/usr/local/bin/cleanforge',
      );

      final filtered = await installer.installGlobal(
        clients: const <McpClient>{McpClient.claude, McpClient.vscode},
      );
      expect(
        filtered,
        equals(<String>[
          p.join(tempDir.path, '.claude.json'),
          p.join(tempDir.path, '.copilot', 'mcp-config.json'),
        ]),
      );

      expect(File(p.join(tempDir.path, '.claude.json')).existsSync(), isTrue);
      expect(
        File(p.join(tempDir.path, '.copilot', 'mcp-config.json')).existsSync(),
        isTrue,
      );
      expect(
        File(p.join(tempDir.path, '.cursor', 'mcp.json')).existsSync(),
        isFalse,
      );

      final allWritten = await installer.installGlobal();
      expect(allWritten.length, equals(5));
      expect(
        File(p.join(tempDir.path, '.gemini', 'settings.json')).existsSync(),
        isTrue,
      );
      expect(
        File(p.join(tempDir.path, '.gemini', 'config', 'mcp_config.json'))
            .existsSync(),
        isTrue,
      );
    });

    test(
        'malformed existing JSON throws FormatException without overwriting file',
        () async {
      final mcpFile = File(p.join(tempDir.path, '.mcp.json'))
        ..writeAsStringSync('{ invalid json !!!');

      final installer = McpConfigInstaller(
        homeDirectory: tempDir.path,
        isWindows: false,
        resolvedExecutable: '/usr/local/bin/cleanforge',
      );

      await expectLater(
        () => installer.installWorkspace(
          tempDir,
          clients: const <McpClient>{McpClient.claude},
        ),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains(mcpFile.path),
          ),
        ),
      );

      expect(mcpFile.readAsStringSync(), equals('{ invalid json !!!'));
    });
  });
}
