import 'dart:io';

Future<void> main() async {
  final outputDir = Directory('lib/src/bundles');
  if (!outputDir.existsSync()) {
    outputDir.createSync(recursive: true);
  }

  final bricks = [
    'bricks/cleanforge',
    'bricks/cleanforge_feature',
  ];

  for (final brickPath in bricks) {
    stdout.writeln('Bundling $brickPath...');
    final result = await Process.run(
      'mason',
      ['bundle', brickPath, '-t', 'dart', '-o', outputDir.path],
      runInShell: true,
    );

    if (result.stdout.toString().isNotEmpty) {
      stdout.write(result.stdout);
    }
    if (result.stderr.toString().isNotEmpty) {
      stderr.write(result.stderr);
    }
    if (result.exitCode != 0) {
      stderr.writeln(
        'Failed to bundle $brickPath (exit code ${result.exitCode}).',
      );
      exit(result.exitCode);
    }
  }

  stdout.writeln('Formatting ${outputDir.path}...');
  final formatResult = await Process.run(
    'dart',
    ['format', outputDir.path],
    runInShell: true,
  );
  if (formatResult.stdout.toString().isNotEmpty) {
    stdout.write(formatResult.stdout);
  }
  if (formatResult.stderr.toString().isNotEmpty) {
    stderr.write(formatResult.stderr);
  }
  if (formatResult.exitCode != 0) {
    stderr.writeln(
      'Failed to format ${outputDir.path} (exit code ${formatResult.exitCode}).',
    );
    exit(formatResult.exitCode);
  }

  stdout.writeln('Bundles generated successfully.');
}
