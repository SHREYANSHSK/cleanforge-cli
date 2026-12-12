import 'dart:io';

Future<void> main() async {
  final outputDir = Directory('lib/src/bundles');
  if (!outputDir.existsSync()) {
    outputDir.createSync(recursive: true);
  }

  const bricks = {
    'bricks/cleanforge': 'cleanforge_bundle.dart',
    'bricks/cleanforge_feature': 'cleanforge_feature_bundle.dart',
  };
  final hookFiles = <String>[];

  for (final brickPath in bricks.keys) {
    for (final relativePath in [
      'brick.yaml',
      'hooks/pre_gen.dart',
      'hooks/post_gen.dart',
    ]) {
      final path = '$brickPath/$relativePath';
      if (!File(path).existsSync()) {
        stderr.writeln('Required brick file not found: $path');
        exitCode = 1;
        return;
      }

      if (relativePath.endsWith('.dart')) {
        hookFiles.add(path);
      }
    }
  }

  final hookAnalysis = await _runCommand(
    'dart',
    ['analyze', ...hookFiles],
    description: 'Analyzing brick generation hooks...',
  );
  if (hookAnalysis != 0) {
    stderr.writeln('Brick hook analysis failed.');
    exitCode = hookAnalysis;
    return;
  }

  for (final entry in bricks.entries) {
    final brickPath = entry.key;
    final result = await _runCommand(
      'mason',
      ['bundle', brickPath, '-t', 'dart', '-o', outputDir.path],
      description: 'Bundling $brickPath...',
    );

    if (result != 0) {
      stderr.writeln(
        'Failed to bundle $brickPath (exit code $result).',
      );
      exitCode = result;
      return;
    }

    final bundleFile = File('${outputDir.path}/${entry.value}');
    if (!bundleFile.existsSync() || bundleFile.lengthSync() == 0) {
      stderr.writeln(
        'Bundle output is missing or empty: ${bundleFile.path}',
      );
      exitCode = 1;
      return;
    }
  }

  final formatResult = await _runCommand(
    'dart',
    ['format', outputDir.path],
    description: 'Formatting ${outputDir.path}...',
  );
  if (formatResult != 0) {
    stderr.writeln(
      'Failed to format ${outputDir.path} (exit code $formatResult).',
    );
    exitCode = formatResult;
    return;
  }

  final bundlePaths =
      bricks.values.map((fileName) => '${outputDir.path}/$fileName').toList();
  final bundleAnalysis = await _runCommand(
    'dart',
    ['analyze', ...bundlePaths],
    description: 'Analyzing generated bundles...',
  );
  if (bundleAnalysis != 0) {
    stderr.writeln('Generated bundle analysis failed.');
    exitCode = bundleAnalysis;
    return;
  }

  stdout.writeln('Bundles generated successfully.');
}

Future<int> _runCommand(
  String executable,
  List<String> arguments, {
  required String description,
}) async {
  stdout.writeln(description);
  try {
    final result = await Process.run(
      executable,
      arguments,
      runInShell: true,
    );
    if (result.stdout.toString().isNotEmpty) {
      stdout.write(result.stdout);
    }
    if (result.stderr.toString().isNotEmpty) {
      stderr.write(result.stderr);
    }
    return result.exitCode;
  } on ProcessException catch (error) {
    stderr.writeln('Could not run $executable: ${error.message}');
    return 1;
  }
}
