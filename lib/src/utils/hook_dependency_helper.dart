import 'dart:io';

import 'package:mason/mason.dart';
import 'package:path/path.dart' as p;

/// Ensures bundled Mason hook dependencies are resolved before executing hooks.
///
/// Attempts `dart pub get --offline` first when `.dart_tool/package_config.json`
/// is missing so offline/cached environments do not fail or stall on network
/// resolution. If offline resolution fails, `mason` will fall back to its
/// standard `dart pub get` behavior.
Future<void> ensureHookDependencies(MasonGenerator generator) async {
  final hook = generator.hooks.preGenHook ?? generator.hooks.postGenHook;
  if (hook == null || generator.hooks.pubspec == null) {
    return;
  }

  final hookDir = File(hook.path).parent;
  final packageConfigFile = File(
    p.join(hookDir.path, '.dart_tool', 'package_config.json'),
  );
  if (packageConfigFile.existsSync()) {
    return;
  }

  try {
    await Process.run(
      'dart',
      ['pub', 'get', '--offline'],
      workingDirectory: hookDir.path,
      runInShell: true,
    );
  } catch (_) {
    // Allow Mason's built-in dependency installer to handle fallback.
  }
}
