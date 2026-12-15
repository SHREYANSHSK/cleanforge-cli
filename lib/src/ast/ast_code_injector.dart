import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';

/// Exception thrown when attempting to inject a method that already exists on
/// the target Dart class.
class DuplicateMethodException implements Exception {
  /// Creates a [DuplicateMethodException].
  const DuplicateMethodException({
    required this.className,
    required this.methodName,
  });

  /// Target class name.
  final String className;

  /// Duplicate method name.
  final String methodName;

  @override
  String toString() =>
      'DuplicateMethodException: Method "$methodName" already exists on class "$className".';
}

/// AST-based Dart source code injector powered by `package:analyzer`.
///
/// Performs exact offset insertions without relying on marker comments inside
/// feature classes.
class AstCodeInjector {
  const AstCodeInjector._();

  /// Returns `true` if [source] has any Dart syntax errors when parsed.
  static bool hasSyntaxErrors(String source) {
    final result = parseString(content: source, throwIfDiagnostics: false);
    return result.errors.isNotEmpty;
  }

  /// Injects [codeSnippet] as a new member inside [className] in [source].
  ///
  /// Throws [StateError] if [className] is not found, and
  /// [DuplicateMethodException] if [methodName] already exists on [className].
  static String injectMethodIntoClass({
    required String source,
    required String className,
    required String methodName,
    required String codeSnippet,
  }) {
    final unit = parseString(content: source, throwIfDiagnostics: false).unit;
    final classNode = _findClass(unit, className);
    if (classNode == null) {
      throw StateError(
        'Could not find class "$className" in Dart source.',
      );
    }

    final body = classNode.body;
    if (body is! BlockClassBody) {
      throw StateError(
        'Class "$className" does not have a block body.',
      );
    }

    final existingMethods = body.members.whereType<MethodDeclaration>();
    for (final method in existingMethods) {
      if (method.name.lexeme == methodName) {
        throw DuplicateMethodException(
          className: className,
          methodName: methodName,
        );
      }
    }

    final insertOffset = body.rightBracket.offset;
    final trimmedSnippet = codeSnippet.trimRight();
    final prefix = _needsLeadingNewline(source, insertOffset) ? '\n' : '';
    final formatted = '$prefix$trimmedSnippet\n';

    return '${source.substring(0, insertOffset)}$formatted${source.substring(insertOffset)}';
  }

  /// Injects [statementSnippet] at the end of the constructor body of
  /// [className] in [source].
  ///
  /// Throws [StateError] if [className] or a constructor with a block body is
  /// not found.
  static String injectStatementIntoConstructor({
    required String source,
    required String className,
    required String statementSnippet,
  }) {
    final unit = parseString(content: source, throwIfDiagnostics: false).unit;
    final classNode = _findClass(unit, className);
    if (classNode == null) {
      throw StateError(
        'Could not find class "$className" in Dart source.',
      );
    }

    final body = classNode.body;
    if (body is! BlockClassBody) {
      throw StateError(
        'Class "$className" does not have a block body.',
      );
    }

    final constructors =
        body.members.whereType<ConstructorDeclaration>().toList();
    if (constructors.isEmpty) {
      throw StateError(
        'Could not find a constructor in class "$className".',
      );
    }

    final targetConstructor = constructors.firstWhere(
      (c) => c.body is BlockFunctionBody,
      orElse: () => constructors.first,
    );

    final ctorBody = targetConstructor.body;
    final trimmed = statementSnippet.trim();

    if (ctorBody is BlockFunctionBody) {
      final blockText =
          source.substring(ctorBody.block.offset, ctorBody.block.end);
      if (blockText.contains(trimmed)) {
        return source;
      }
      final insertOffset = ctorBody.block.rightBracket.offset;
      final prefix = _needsLeadingNewline(source, insertOffset) ? '\n' : '';
      return '${source.substring(0, insertOffset)}$prefix  $trimmed\n${source.substring(insertOffset)}';
    }

    if (ctorBody is EmptyFunctionBody) {
      final semicolonOffset = ctorBody.semicolon.offset;
      final replacement = ' {\n    $trimmed\n  }';
      return '${source.substring(0, semicolonOffset)}$replacement${source.substring(semicolonOffset + 1)}';
    }

    throw StateError(
      'Constructor in "$className" has an unsupported body type.',
    );
  }

  /// Appends a top-level declaration [codeSnippet] named [declarationName] to
  /// the end of [source].
  ///
  /// If a top-level class or function with [declarationName] already exists,
  /// [source] is returned unchanged.
  static String appendTopLevelDeclaration({
    required String source,
    required String declarationName,
    required String codeSnippet,
  }) {
    final unit = parseString(content: source, throwIfDiagnostics: false).unit;

    for (final decl in unit.declarations) {
      if (decl is ClassDeclaration &&
          decl.namePart.typeName.lexeme == declarationName) {
        return source;
      }
      if (decl is FunctionDeclaration && decl.name.lexeme == declarationName) {
        return source;
      }
    }

    final trimmedSource = source.trimRight();
    final trimmedSnippet = codeSnippet.trim();
    return '$trimmedSource\n\n$trimmedSnippet\n';
  }

  /// Appends [testGroupSnippet] inside the top-level `main()` function's body
  /// in [source], unless a `group('$groupName', ...)` call already exists.
  ///
  /// Throws [StateError] if `main()` with a block body is not found.
  static String appendTestGroupToMain({
    required String source,
    required String groupName,
    required String testGroupSnippet,
  }) {
    final unit = parseString(content: source, throwIfDiagnostics: false).unit;

    FunctionDeclaration? mainDecl;
    for (final decl in unit.declarations) {
      if (decl is FunctionDeclaration && decl.name.lexeme == 'main') {
        mainDecl = decl;
        break;
      }
    }

    if (mainDecl == null) {
      throw StateError('Could not find top-level main() function.');
    }

    final body = mainDecl.functionExpression.body;
    if (body is! BlockFunctionBody) {
      throw StateError('main() does not have a block body.');
    }

    final visitor = _GroupFinder(groupName);
    body.visitChildren(visitor);
    if (visitor.found) {
      return source;
    }

    final insertOffset = body.block.rightBracket.offset;
    final prefix = _needsLeadingNewline(source, insertOffset) ? '\n' : '';
    final trimmedSnippet = testGroupSnippet.trimRight();

    return '${source.substring(0, insertOffset)}$prefix$trimmedSnippet\n${source.substring(insertOffset)}';
  }

  static ClassDeclaration? _findClass(CompilationUnit unit, String className) {
    for (final decl in unit.declarations) {
      if (decl is ClassDeclaration &&
          decl.namePart.typeName.lexeme == className) {
        return decl;
      }
    }
    return null;
  }

  static bool _needsLeadingNewline(String source, int offset) {
    if (offset <= 0) return false;
    var i = offset - 1;
    while (i >= 0 && (source[i] == ' ' || source[i] == '\t')) {
      i--;
    }
    return i >= 0 && source[i] != '\n';
  }
}

class _GroupFinder extends RecursiveAstVisitor<void> {
  _GroupFinder(this.targetName);

  final String targetName;
  bool found = false;

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (node.methodName.name == 'group' &&
        node.argumentList.arguments.isNotEmpty) {
      final firstArg = node.argumentList.arguments.first;
      if (firstArg is SimpleStringLiteral && firstArg.value == targetName) {
        found = true;
        return;
      }
    }
    super.visitMethodInvocation(node);
  }
}
