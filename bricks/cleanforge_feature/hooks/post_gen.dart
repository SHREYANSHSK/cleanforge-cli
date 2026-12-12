import 'dart:io';
import 'package:mason/mason.dart';
import 'src/help_message.dart' as showFeatureHelpMsg;

Future<void> run(HookContext context) async {
  final featureName = (context.vars['feat'] as String?)?.trim() ?? '';
  final projectName = (context.vars['project_name'] as String?)?.trim() ?? '';
  final stateManagement =
      (context.vars['state_management'] as String?)?.trim() ?? 'getx';

  /// Validate inputs (should be set by pre_gen.dart)
  if (featureName.isEmpty) {
    context.logger.err(
        'Error: feat is missing or empty. Please provide a valid feature name using --feat or interactive prompt.');
    return;
  }
  if (projectName.isEmpty) {
    context.logger.err(
        'Error: project_name is missing or empty. Check .cleanforge/config.json or provide --project_name.');
    return;
  }
  if (stateManagement.isEmpty) {
    context.logger.err(
        'Error: state_management is missing or empty. Defaulting to "getx".');
    return;
  }

  /// Warn if state_management isn't getx
  if (stateManagement != 'getx') {
    context.logger.warn(
        'Custom state_management "$stateManagement" detected, but feature templates are GetX-only (as of now). Update templates for support.');
  }

  context.logger.info('Using project_name: $projectName');
  context.logger.info('Using state_management: $stateManagement');

  /// Convert feature name
  final snake = featureName.snakeCase;
  final camel = featureName.camelCase;
  final pascal = featureName.pascalCase;

  /// Update app_routes.dart with scoped markers
  final routesFile = File('lib/routes/app_routes.dart');
  if (await routesFile.exists()) {
    final content = await routesFile.readAsString();
    final insertPoint = content.lastIndexOf('}');
    if (insertPoint != -1) {
      final updated = _injectScopedBlock(
        content,
        featureName: snake,
        code: "  static const $camel = '/$snake';",
        indent: '  ',
        insertOffset: (src) => src.lastIndexOf('}'),
      );
      await routesFile.writeAsString(updated);
      context.logger.info('✅ Updated app_routes.dart with route: /$snake');
    } else {
      context.logger
          .warn('⚠️ Could not update app_routes.dart (missing closing brace).');
    }
  } else {
    context.logger.warn('⚠️ app_routes.dart not found. Skipping route update.');
  }

  /// Update app_pages.dart with scoped markers
  final pagesFile = File('lib/routes/app_pages.dart');
  if (await pagesFile.exists()) {
    var content = await pagesFile.readAsString();
    final importRoutes = "import 'package:$projectName/routes/app_routes.dart';";
    if (!content.contains(importRoutes)) {
      content = '$importRoutes\n$content';
    }

    final importBlock = '''
import 'package:$projectName/features/$snake/presentation/bindings/${snake}_binding.dart';
import 'package:$projectName/features/$snake/presentation/pages/${snake}_page.dart';''';

    content = _injectScopedBlock(
      content,
      featureName: snake,
      code: importBlock,
      insertOffset: (_) => 0,
      blockMatcher: (existing) => existing.contains('import '),
    );

    final listStart = content.indexOf('static final pages = [');
    if (listStart != -1) {
      final listEnd = content.indexOf('];', listStart);
      if (listEnd != -1) {
        final pageCode = '''    GetPage(
      name: AppRoutes.$camel,
      page: () => const ${pascal}Page(),
      binding: ${pascal}Binding(),
    ),''';

        final hasExistingPageBlock = _hasMatchingBlock(
          content,
          snake,
          (existing) => existing.contains('GetPage('),
        );

        if (!hasExistingPageBlock) {
          content = _ensureTrailingCommaBeforeListEnd(content, listStart, listEnd);
        }

        content = _injectScopedBlock(
          content,
          featureName: snake,
          code: pageCode,
          indent: '    ',
          blockMatcher: (existing) => existing.contains('GetPage('),
          insertOffset: (src) {
            final start = src.indexOf('static final pages = [');
            return src.indexOf('];', start);
          },
        );
        await pagesFile.writeAsString(content);
        context.logger.info('✅ Updated app_pages.dart with ${pascal}Page');
      } else {
        context.logger.warn(
            '⚠️ Could not update app_pages.dart (missing pages list end).');
      }
    } else {
      context.logger
          .warn('⚠️ Could not update app_pages.dart (missing pages list).');
    }
  } else {
    context.logger.warn('⚠️ app_pages.dart not found. Skipping page update.');
  }

  /// Update API Endpoints file with scoped markers
  final apiEndpointsFile =
      File('lib/common/resources/network_resources/api_endpoints.dart');
  if (await apiEndpointsFile.exists()) {
    final apiContent = await apiEndpointsFile.readAsString();
    final insertPoint = apiContent.lastIndexOf('}');
    if (insertPoint != -1) {
      final updated = _injectScopedBlock(
        apiContent,
        featureName: snake,
        code:
            '  static String ${snake}DataEndPointById(id) => "/api/sample/$snake/\$id";',
        indent: '  ',
        insertOffset: (src) => src.lastIndexOf('}'),
      );
      await apiEndpointsFile.writeAsString(updated);
      context.logger.info(
          '✅ Added new endpoint: /api/sample/$snake in api_endpoints.dart');
    } else {
      context.logger.warn(
          '⚠️ Could not update api_endpoints.dart (missing closing brace).');
    }
  } else {
    context.logger.warn(
        '⚠️ api_endpoints.dart not found at lib/common/resources/network_resources/. Skipping API update.');
  }

  /// --- FORMAT ALL DART FILES ---
  try {
    context.logger.info('Running "dart format" to clean up all files...');
    final result = await Process.run(
      'dart',
      ['format', '.'],
      runInShell: true,
    );

    if (result.exitCode == 0) {
      context.logger.success('✅ Code formatted successfully.');
    } else {
      context.logger.warn(
          '⚠️ dart format exited with code ${result.exitCode}: ${result.stderr}');
    }
  } catch (e) {
    context.logger.warn('⚠️ dart format failed: $e');
  }

  /// --- Apply DART FIX ---
  try {
    context.logger.info('Running "dart fix" to fix all files...');
    final result = await Process.run(
      'dart',
      ['fix', '--apply'],
      runInShell: true,
    );

    if (result.exitCode == 0) {
      context.logger.success('✅ Code fixed successfully.');
    } else {
      context.logger.warn(
          '⚠️ dart fix exited with code ${result.exitCode}: ${result.stderr}');
    }
  } catch (e) {
    context.logger.warn('⚠️ dart fix failed: $e');
  }

  context.logger.success('🎉 Feature "$featureName" added successfully!');
  context.logger.info('Run `flutter pub get` if needed.');

  showFeatureHelpMsg.showFeatureHelpMessage(context, featureName);
}

RegExp _scopedBlockRegExp(String featureName) {
  final start = RegExp.escape('// [CLEANFORGE:$featureName:START]');
  final end = RegExp.escape('// [CLEANFORGE:$featureName:END]');
  return RegExp(
    '^[ \\t]*$start[ \\t]*\\r?\\n[\\s\\S]*?^[ \\t]*$end[ \\t]*',
    multiLine: true,
  );
}

bool _hasMatchingBlock(
  String content,
  String featureName,
  bool Function(String existingBlock) matcher,
) {
  for (final match in _scopedBlockRegExp(featureName).allMatches(content)) {
    if (matcher(match.group(0)!)) {
      return true;
    }
  }
  return false;
}

String _injectScopedBlock(
  String content, {
  required String featureName,
  required String code,
  required int Function(String src) insertOffset,
  String indent = '',
  bool Function(String existingBlock)? blockMatcher,
}) {
  final wrapped = '$indent// [CLEANFORGE:$featureName:START]\n'
      '${code.trimRight()}\n'
      '$indent// [CLEANFORGE:$featureName:END]';

  for (final match in _scopedBlockRegExp(featureName).allMatches(content)) {
    final existing = match.group(0)!;
    if (blockMatcher == null || blockMatcher(existing)) {
      return content.replaceRange(match.start, match.end, wrapped);
    }
  }

  final offset = insertOffset(content);
  return '${content.substring(0, offset)}$wrapped\n${content.substring(offset)}';
}

String _ensureTrailingCommaBeforeListEnd(
  String content,
  int listStart,
  int listEnd,
) {
  // Walk backwards from listEnd skipping whitespace and `// ...` comment lines.
  final slice = content.substring(listStart, listEnd);
  final lines = slice.split('\n');
  for (var i = lines.length - 1; i >= 0; i--) {
    final withoutComment = lines[i].replaceFirst(RegExp(r'//.*$'), '').trimRight();
    if (withoutComment.isEmpty) continue;
    if (withoutComment.endsWith(',') || withoutComment.endsWith('[')) {
      return content;
    }
    // Insert comma after the last non-comment code character on this line.
    var offsetInSlice = 0;
    for (var j = 0; j < i; j++) {
      offsetInSlice += lines[j].length + 1;
    }
    final insertAt = listStart + offsetInSlice + withoutComment.length;
    return '${content.substring(0, insertAt)},${content.substring(insertAt)}';
  }
  return content;
}
