import 'dart:io';

/// Engine for feature-scoped reversible auto-wiring using
/// `// [CLEANFORGE:<feature>:START]` and `// [CLEANFORGE:<feature>:END]` markers.
class ScopedWiring {
  const ScopedWiring._();

  /// Returns the opening marker comment for [featureName].
  static String startMarker(String featureName) =>
      '// [CLEANFORGE:$featureName:START]';

  /// Returns the closing marker comment for [featureName].
  static String endMarker(String featureName) =>
      '// [CLEANFORGE:$featureName:END]';

  /// Wraps [code] inside scoped markers for [featureName].
  static String wrapBlock(
    String featureName,
    String code, {
    String indent = '',
  }) {
    final trimmed = code.trimRight();
    final buffer = StringBuffer()
      ..writeln('$indent${startMarker(featureName)}')
      ..writeln(trimmed)
      ..write('$indent${endMarker(featureName)}');
    return buffer.toString();
  }

  /// Returns `true` if [content] contains a scoped block for [featureName].
  static bool hasFeatureBlock(String content, String featureName) {
    return _blockRegExp(featureName).hasMatch(content);
  }

  /// Idempotently injects [code] wrapped in [featureName] markers into
  /// [content].
  ///
  /// If an existing scoped block for [featureName] matches [blockMatcher]
  /// (or any existing block for [featureName] when [blockMatcher] is `null`),
  /// that block is replaced in-place instead of duplicating registrations.
  /// Otherwise, a new scoped block is inserted at [insertOffset].
  static String injectBlock(
    String content, {
    required String featureName,
    required String code,
    required int Function(String content) insertOffset,
    String indent = '',
    bool Function(String existingBlock)? blockMatcher,
    String beforeBlock = '',
    String afterBlock = '\n',
  }) {
    final wrapped = wrapBlock(featureName, code, indent: indent);
    final regex = _blockRegExp(featureName, includeTrailingNewline: false);

    for (final match in regex.allMatches(content)) {
      final existing = match.group(0)!;
      if (blockMatcher == null || blockMatcher(existing)) {
        return content.replaceRange(match.start, match.end, wrapped);
      }
    }

    final offset = insertOffset(content);
    if (offset < 0 || offset > content.length) {
      throw RangeError.range(offset, 0, content.length, 'insertOffset');
    }

    return '${content.substring(0, offset)}'
        '$beforeBlock$wrapped$afterBlock'
        '${content.substring(offset)}';
  }

  /// Idempotently injects a top-level block (e.g., imports) at the start of
  /// [content].
  static String injectAtTop(
    String content, {
    required String featureName,
    required String code,
    bool Function(String existingBlock)? blockMatcher,
  }) {
    return injectBlock(
      content,
      featureName: featureName,
      code: code,
      insertOffset: (_) => 0,
      blockMatcher: blockMatcher,
      beforeBlock: '',
      afterBlock: '\n',
    );
  }

  /// Idempotently injects a member block right before the last closing brace
  /// `}` in [content].
  ///
  /// Throws a [FormatException] if [content] has no closing brace `}`.
  static String injectBeforeLastBrace(
    String content, {
    required String featureName,
    required String code,
    String indent = '  ',
    bool Function(String existingBlock)? blockMatcher,
  }) {
    return injectBlock(
      content,
      featureName: featureName,
      code: code,
      insertOffset: (src) {
        final idx = src.lastIndexOf('}');
        if (idx == -1) {
          throw const FormatException(
            'Could not find closing brace "}" for scoped injection.',
          );
        }
        return idx;
      },
      indent: indent,
      blockMatcher: blockMatcher,
      beforeBlock: '',
      afterBlock: '\n',
    );
  }

  /// Strips all `// [CLEANFORGE:<featureName>:START]` through
  /// `// [CLEANFORGE:<featureName>:END]` blocks from [content] and cleans up
  /// extra blank lines left behind.
  static String stripFeatureBlocks(String content, String featureName) {
    final regex = _blockRegExp(featureName, includeTrailingNewline: true);
    if (!regex.hasMatch(content)) {
      return content;
    }

    final lineEnding = content.contains('\r\n') ? '\r\n' : '\n';
    var updated = content.replaceAll(regex, '');

    // Normalize runs of 3+ blank lines down to at most 2 newlines.
    updated = updated.replaceAll(
      RegExp(r'(\r?\n){3,}'),
      '$lineEnding$lineEnding',
    );

    // Clean up leading blank lines if the removed block was at the top.
    updated = updated.replaceFirst(RegExp(r'^(\r?\n)+'), '');

    // Clean up blank lines directly preceding a closing brace or bracket left
    // behind by block removal.
    updated = updated.replaceAllMapped(
      RegExp(r'(\r?\n){2,}([ \t]*(?:\}|\]))'),
      (match) => '$lineEnding${match.group(2)}',
    );

    return updated;
  }

  /// Recursively scans `.dart` files in [directory] and strips all scoped
  /// blocks belonging to [featureName].
  ///
  /// Returns the list of modified [File]s.
  static Future<List<File>> stripFeatureFromDirectory(
    Directory directory,
    String featureName,
  ) async {
    final modified = <File>[];
    if (!await directory.exists()) {
      return modified;
    }

    await for (final entity in directory.list(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) {
        continue;
      }

      final original = await entity.readAsString();
      if (!hasFeatureBlock(original, featureName)) {
        continue;
      }

      final stripped = stripFeatureBlocks(original, featureName);
      if (stripped != original) {
        await entity.writeAsString(stripped);
        modified.add(entity);
      }
    }

    return modified;
  }

  static RegExp _blockRegExp(
    String featureName, {
    bool includeTrailingNewline = true,
  }) {
    final start = RegExp.escape(startMarker(featureName));
    final end = RegExp.escape(endMarker(featureName));
    final suffix = includeTrailingNewline ? r'[ \t]*(?:\r?\n)?' : r'[ \t]*';
    return RegExp(
      '^[ \\t]*$start[ \\t]*\\r?\\n[\\s\\S]*?^[ \\t]*$end$suffix',
      multiLine: true,
    );
  }
}
