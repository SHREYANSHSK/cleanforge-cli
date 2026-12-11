import 'dart:io';

import 'package:cleanforge_cli/cleanforge_cli.dart';

Future<void> main(List<String> args) async {
  final exitCode = await CleanforgeCommandRunner().run(args);
  await _flushThenExit(exitCode);
}

Future<void> _flushThenExit(int status) async {
  await Future.wait<void>([
    stdout.flush(),
    stderr.flush(),
  ]);
  exit(status);
}
