import 'dart:io';

import 'package:cleanforge_cli/src/command_runner.dart'
    deferred as command_runner;
import 'package:cleanforge_cli/src/mcp/mcp_server.dart';

Future<void> main(List<String> args) async {
  if (args.length == 1 && args.single == 'mcp') {
    await McpServer().serve();
    return;
  }

  await command_runner.loadLibrary();
  final exitCode = await command_runner.CleanforgeCommandRunner().run(args);
  await _flushThenExit(exitCode);
}

Future<void> _flushThenExit(int status) async {
  await Future.wait<void>([
    stdout.flush(),
    stderr.flush(),
  ]);
  exit(status);
}
