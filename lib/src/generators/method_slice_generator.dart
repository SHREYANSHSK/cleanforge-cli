import 'dart:io';

import 'package:path/path.dart' as p;

import '../ast/ast_code_injector.dart';
import '../ast/method_signature.dart';
import '../config/cleanforge_config.dart';

/// Represents a single file creation or modification planned by
/// [MethodSliceGenerator].
class PlannedFileEdit {
  /// Creates a [PlannedFileEdit].
  const PlannedFileEdit({
    required this.relativePath,
    required this.content,
    required this.isNewFile,
    required this.summary,
  });

  /// Path relative to the Flutter project root.
  final String relativePath;

  /// Full updated file contents.
  final String content;

  /// Whether this file will be newly created (vs. modified in place).
  final bool isNewFile;

  /// Human-readable summary of the change for `--dry-run` output.
  final String summary;
}

/// Coordinates vertical-slice AST edits across Data, Domain, Presentation,
/// DI, and paired unit test files for `cleanforge method`.
class MethodSliceGenerator {
  /// Creates a [MethodSliceGenerator].
  const MethodSliceGenerator({
    required this.projectDir,
    required this.config,
    required this.signature,
  });

  /// Root directory of the target Flutter project.
  final Directory projectDir;

  /// Loaded `cleanforge.yaml` configuration.
  final CleanforgeConfig config;

  /// Parsed method signature.
  final MethodSignature signature;

  /// Computes all planned file edits in memory without writing to disk.
  List<PlannedFileEdit> planEdits() {
    final packageName = _detectPackageName();
    final edits = <PlannedFileEdit>[];

    // 0. API Endpoints (if api_endpoints.dart exists)
    final apiEndpointEdit = _planApiEndpointsEdit();
    if (apiEndpointEdit != null) {
      edits.add(apiEndpointEdit);
    }

    // 1. Remote DataSource
    edits.add(_planRemoteDataSourceEdit(packageName));

    // 2. Domain Repository interface
    edits.add(_planRepositoryInterfaceEdit(packageName));

    // 3. Data Repository implementation
    edits.add(_planRepositoryImplEdit());

    // 4. UseCase + DI (only when !config.leanDomain)
    if (!config.leanDomain) {
      edits.add(_planUseCaseFile(packageName));
      final diEdit = _planServiceLocatorEdit(packageName);
      if (diEdit != null) {
        edits.add(diEdit);
      }
    }

    // 5. Presentation layer (branched by config.state)
    edits.addAll(_planPresentationEdits(packageName));

    // 6. Paired Unit Test file (if present)
    final testEdit = _planTestEdit();
    if (testEdit != null) {
      edits.add(testEdit);
    }

    return edits;
  }

  /// Writes all [edits] to disk under [projectDir].
  Future<List<String>> applyEdits(List<PlannedFileEdit> edits) async {
    final writtenPaths = <String>[];
    for (final edit in edits) {
      final file = File(p.join(projectDir.path, edit.relativePath));
      if (!file.parent.existsSync()) {
        await file.parent.create(recursive: true);
      }
      await file.writeAsString(edit.content);
      writtenPaths.add(file.path);
    }
    return writtenPaths;
  }

  String _detectPackageName() {
    final pubspec = File(p.join(projectDir.path, 'pubspec.yaml'));
    if (pubspec.existsSync()) {
      final match = RegExp(r'^name:\s*(.+)$', multiLine: true)
          .firstMatch(pubspec.readAsStringSync());
      if (match != null) {
        return match.group(1)!.trim();
      }
    }
    return p.basename(projectDir.path);
  }

  String _resolveRelativeFile(List<String> candidates) {
    for (final rel in candidates) {
      if (File(p.join(projectDir.path, rel)).existsSync()) {
        return rel;
      }
    }
    throw StateError(
      'Required file not found. Checked: ${candidates.join(', ')}',
    );
  }

  String _readRelative(String relPath) {
    return File(p.join(projectDir.path, relPath)).readAsStringSync();
  }

  PlannedFileEdit? _planApiEndpointsEdit() {
    final relPath = p.join(
      'lib',
      'common',
      'resources',
      'network_resources',
      'api_endpoints.dart',
    );
    final file = File(p.join(projectDir.path, relPath));
    if (!file.existsSync()) return null;

    var source = file.readAsStringSync();
    final memberName = signature.apiEndpointMemberName;
    if (RegExp(r'\b' + RegExp.escape(memberName) + r'\b').hasMatch(source)) {
      return null;
    }

    final feat = signature.featureName;
    final declaration = signature.apiEndpointDeclaration;
    final startMarker = '// [CLEANFORGE:$feat:START]';
    final endMarker = '// [CLEANFORGE:$feat:END]';
    final endIdx = source.indexOf(endMarker);

    if (source.contains(startMarker) && endIdx != -1) {
      final lineStart = source.lastIndexOf('\n', endIdx - 1) + 1;
      source =
          '${source.substring(0, lineStart)}$declaration\n${source.substring(lineStart)}';
    } else {
      final lastBrace = source.lastIndexOf('}');
      if (lastBrace == -1) return null;
      final wrappedBlock = '  $startMarker\n$declaration\n  $endMarker\n';
      source =
          '${source.substring(0, lastBrace)}$wrappedBlock${source.substring(lastBrace)}';
    }

    return PlannedFileEdit(
      relativePath: relPath,
      content: source,
      isNewFile: false,
      summary: 'Add APIEndpoints.$memberName (${signature.endpointPath})',
    );
  }

  PlannedFileEdit _planRemoteDataSourceEdit(String packageName) {
    final feat = signature.featureName;
    final pascal = signature.featurePascalName;
    final relPath = _resolveRelativeFile([
      p.join(
        'lib',
        'features',
        feat,
        'data',
        'datasources',
        'remote',
        '${feat}_remote_datasource.dart',
      ),
      p.join(
        'lib',
        'features',
        feat,
        'data',
        'datasources',
        '${feat}_remote_datasource.dart',
      ),
    ]);

    var source = _readRelative(relPath);
    final apiEndpointsFile = File(
      p.join(
        projectDir.path,
        'lib',
        'common',
        'resources',
        'network_resources',
        'api_endpoints.dart',
      ),
    );
    final useApiEndpoints = apiEndpointsFile.existsSync();
    if (useApiEndpoints) {
      source = _ensureImport(
        source,
        "import 'package:$packageName/common/resources/network_resources/api_endpoints.dart';",
      );
    }

    final interfaceSnippet =
        '  ${signature.dataSourceReturnType} ${signature.methodName}(${signature.namedParamDeclarations});';

    source = AstCodeInjector.injectMethodIntoClass(
      source: source,
      className: '${pascal}RemoteDataSource',
      methodName: signature.methodName,
      codeSnippet: interfaceSnippet,
    );

    final implSnippet =
        _buildRemoteDataSourceImplMethod(useApiEndpoints: useApiEndpoints);
    source = AstCodeInjector.injectMethodIntoClass(
      source: source,
      className: '${pascal}RemoteDataSourceImpl',
      methodName: signature.methodName,
      codeSnippet: implSnippet,
    );

    return PlannedFileEdit(
      relativePath: relPath,
      content: source,
      isNewFile: false,
      summary:
          'Inject ${signature.methodName}() into ${pascal}RemoteDataSource & Impl (${signature.httpVerb.toUpperCase()})',
    );
  }

  String _buildRemoteDataSourceImplMethod({required bool useApiEndpoints}) {
    final verb = signature.httpVerb;
    final declaredParamNames = signature.params.map((p) => p.name).toSet();
    final nonPathParams = signature.nonPathParams;
    final paramsMap = nonPathParams
        .map((param) => "'${param.name}': ${param.name}")
        .join(', ');

    final String endpointExpr;
    final missingPathVars = <String>[];
    if (useApiEndpoints) {
      if (signature.pathVariables.isEmpty) {
        endpointExpr = 'APIEndpoints.${signature.apiEndpointMemberName}';
      } else {
        final args = signature.pathVariables.map((v) {
          if (declaredParamNames.contains(v)) return v;
          missingPathVars.add(v);
          return "''";
        }).join(', ');
        endpointExpr = 'APIEndpoints.${signature.apiEndpointMemberName}($args)';
      }
    } else {
      endpointExpr = "'${signature.dartEndpointPath}'";
    }

    final String clientCall;
    if (nonPathParams.isEmpty) {
      clientCall = '_restClient.$verb($endpointExpr)';
    } else if (verb == 'get') {
      clientCall =
          '_restClient.get($endpointExpr, queryParameters: {$paramsMap})';
    } else {
      clientCall = '_restClient.$verb($endpointExpr, data: {$paramsMap})';
    }

    final String bodyReturn;
    if (signature.isVoid) {
      bodyReturn = '      await $clientCall;';
    } else if (signature.isEntityList) {
      final dataType = signature.dataSourceType;
      final innerModel = dataType.substring(5, dataType.length - 1);
      bodyReturn = '''      final response = await $clientCall;
      return (response as List<dynamic>)
          .map((e) => $innerModel.fromJson(e as Map<String, dynamic>))
          .toList();''';
    } else if (signature.returnsEntity) {
      bodyReturn = '''      final response = await $clientCall;
      return ${signature.dataSourceType}.fromJson(response as Map<String, dynamic>);''';
    } else {
      bodyReturn = '''      final response = await $clientCall;
      return response as ${signature.dataSourceType};''';
    }

    final missingNote = missingPathVars.isEmpty
        ? ''
        : ' Pass path variable(s): ${missingPathVars.join(', ')}.';
    final todoComment = useApiEndpoints
        ? '// TODO(ai): Verify APIEndpoints.${signature.apiEndpointMemberName}, payload parameters, and DTO parsing.$missingNote'
        : "// TODO(ai): Verify endpoint '${signature.endpointPath}', payload parameters, and DTO parsing.$missingNote";

    return '''
  @override
  ${signature.dataSourceReturnType} ${signature.methodName}(${signature.namedParamDeclarations}) async {
    try {
      $todoComment
$bodyReturn
    } on NoInternetException {
      rethrow;
    } on APIException {
      rethrow;
    } catch (e, stackTrace) {
      Log.warning(
        'Unexpected error in ${signature.methodName}',
        e,
        stackTrace,
      );
      throw APIException(message: e.toString(), statusCode: -1);
    }
  }''';
  }

  PlannedFileEdit _planRepositoryInterfaceEdit(String packageName) {
    final feat = signature.featureName;
    final pascal = signature.featurePascalName;
    final relPath = _resolveRelativeFile([
      p.join(
        'lib',
        'features',
        feat,
        'domain',
        'repositories',
        '${feat}_repository.dart',
      ),
    ]);

    var source = _readRelative(relPath);
    if (config.errorHandling == 'result') {
      source = _ensureImport(
        source,
        "import 'package:$packageName/common/core/utils/errors/result.dart';",
      );
    } else {
      source = _ensureImport(
        source,
        "import 'package:fpdart/fpdart.dart';",
      );
      source = _ensureImport(
        source,
        "import 'package:$packageName/common/core/utils/errors/failures.dart';",
      );
    }

    final repoReturnType = config.errorHandling == 'result'
        ? 'Future<Result<${signature.domainType}>>'
        : 'Future<Either<Failure, ${signature.domainType}>>';

    final snippet =
        '  $repoReturnType ${signature.methodName}(${signature.namedParamDeclarations});';

    source = AstCodeInjector.injectMethodIntoClass(
      source: source,
      className: '${pascal}Repository',
      methodName: signature.methodName,
      codeSnippet: snippet,
    );

    return PlannedFileEdit(
      relativePath: relPath,
      content: source,
      isNewFile: false,
      summary: 'Inject ${signature.methodName}() into ${pascal}Repository',
    );
  }

  PlannedFileEdit _planRepositoryImplEdit() {
    final feat = signature.featureName;
    final pascal = signature.featurePascalName;
    final relPath = _resolveRelativeFile([
      p.join(
        'lib',
        'features',
        feat,
        'data',
        'repositories',
        '${feat}_repository_impl.dart',
      ),
    ]);

    var source = _readRelative(relPath);
    final isResult = config.errorHandling == 'result';
    final repoReturnType = isResult
        ? 'Future<Result<${signature.domainType}>>'
        : 'Future<Either<Failure, ${signature.domainType}>>';

    final okWrap = isResult ? 'Success' : 'Right';
    final errWrap = isResult ? 'Err' : 'Left';

    final String callAndReturn;
    if (signature.isVoid) {
      callAndReturn =
          '''      await remoteDataSource.${signature.methodName}(${signature.namedParamPassThrough});
      return const $okWrap(null);''';
    } else if (signature.isEntityList) {
      callAndReturn =
          '''      final result = await remoteDataSource.${signature.methodName}(${signature.namedParamPassThrough});
      return $okWrap(result.map((e) => e.toEntity()).toList());''';
    } else if (signature.returnsEntity) {
      callAndReturn =
          '''      final result = await remoteDataSource.${signature.methodName}(${signature.namedParamPassThrough});
      return $okWrap(result.toEntity());''';
    } else {
      callAndReturn =
          '''      final result = await remoteDataSource.${signature.methodName}(${signature.namedParamPassThrough});
      return $okWrap(result);''';
    }

    final snippet = '''
  @override
  $repoReturnType ${signature.methodName}(${signature.namedParamDeclarations}) async {
    try {
$callAndReturn
    } on APIException catch (e) {
      Log.error('API Exception: \${e.message}');
      return $errWrap(ServerFailure(e.message));
    } on StorageException catch (e) {
      Log.error('Storage Exception: \${e.message}');
      return $errWrap(CacheFailure(e.message));
    } catch (e, stackTrace) {
      Log.error(
        'Unexpected error in ${pascal}RepositoryImpl.${signature.methodName}',
        e,
        stackTrace,
      );
      return $errWrap(ServerFailure(e.toString()));
    }
  }''';

    source = AstCodeInjector.injectMethodIntoClass(
      source: source,
      className: '${pascal}RepositoryImpl',
      methodName: signature.methodName,
      codeSnippet: snippet,
    );

    return PlannedFileEdit(
      relativePath: relPath,
      content: source,
      isNewFile: false,
      summary: 'Implement ${signature.methodName}() in ${pascal}RepositoryImpl',
    );
  }

  PlannedFileEdit _planUseCaseFile(String packageName) {
    final feat = signature.featureName;
    final featPascal = signature.featurePascalName;
    final methodPascal = signature.pascalMethodName;
    final relPath = p.join(
      'lib',
      'features',
      feat,
      'domain',
      'usecases',
      '${signature.snakeMethodName}_usecase.dart',
    );

    final isResult = config.errorHandling == 'result';
    final returnType = isResult
        ? 'Future<Result<${signature.domainType}>>'
        : 'Future<Either<Failure, ${signature.domainType}>>';

    final errorImports = isResult
        ? "import 'package:$packageName/common/core/utils/errors/result.dart';"
        : "import 'package:fpdart/fpdart.dart';\nimport 'package:$packageName/common/core/utils/errors/failures.dart';";

    final String body;
    if (signature.params.isEmpty) {
      body = '''
import 'package:$packageName/common/core/utils/use_cases/use_cases.dart';
$errorImports
import 'package:$packageName/features/$feat/domain/entities/${feat}_entity.dart';
import 'package:$packageName/features/$feat/domain/repositories/${feat}_repository.dart';

class ${methodPascal}UseCase
    implements UseCaseWithoutParams<${signature.domainType}> {
  final ${featPascal}Repository repository;

  ${methodPascal}UseCase(this.repository);

  @override
  $returnType call() async {
    return repository.${signature.methodName}();
  }
}
''';
    } else {
      final paramFields = signature.params
          .map((param) => '  final ${param.type} ${param.name};')
          .join('\n');
      final paramCtorArgs = signature.params
          .map((param) => '    required this.${param.name},')
          .join('\n');

      body = '''
import 'package:$packageName/common/core/utils/use_cases/use_cases.dart';
$errorImports
import 'package:$packageName/features/$feat/domain/entities/${feat}_entity.dart';
import 'package:$packageName/features/$feat/domain/repositories/${feat}_repository.dart';

class ${methodPascal}UseCase
    implements
        UseCaseWithParams<${signature.domainType}, ${methodPascal}UseCaseParams> {
  final ${featPascal}Repository repository;

  ${methodPascal}UseCase(this.repository);

  @override
  $returnType call(${methodPascal}UseCaseParams params) async {
    return repository.${signature.methodName}(${signature.useCaseParamsPassThrough});
  }
}

class ${methodPascal}UseCaseParams {
$paramFields

  const ${methodPascal}UseCaseParams({
$paramCtorArgs
  });
}
''';
    }

    return PlannedFileEdit(
      relativePath: relPath,
      content: body,
      isNewFile: true,
      summary: 'Create ${methodPascal}UseCase',
    );
  }

  PlannedFileEdit? _planServiceLocatorEdit(String packageName) {
    if (config.state != 'cubit' && config.state != 'bloc') {
      return null;
    }

    final relPath = p.join('lib', 'app', 'di', 'service_locator.dart');
    final file = File(p.join(projectDir.path, relPath));
    if (!file.existsSync()) return null;

    var source = file.readAsStringSync();
    final feat = signature.featureName;
    final methodPascal = signature.pascalMethodName;
    final useCaseImport =
        "import 'package:$packageName/features/$feat/domain/usecases/${signature.snakeMethodName}_usecase.dart';";
    final registrationLine =
        '  sl.registerLazySingleton(() => ${methodPascal}UseCase(sl()));';

    if (source.contains(registrationLine)) {
      return null;
    }

    source = _ensureImport(source, useCaseImport);

    final endMarker = '// [CLEANFORGE:$feat:END]';
    final startMarker = '// [CLEANFORGE:$feat:START]';
    final regAnchor = source.indexOf('sl.register');
    final markerIdx = regAnchor != -1
        ? source.indexOf(endMarker, regAnchor)
        : source.indexOf(endMarker);

    if (markerIdx != -1 && source.contains(startMarker)) {
      source =
          '${source.substring(0, markerIdx)}$registrationLine\n  ${source.substring(markerIdx)}';
    } else {
      final lastBrace = source.lastIndexOf('}');
      if (lastBrace != -1) {
        source =
            '${source.substring(0, lastBrace)}$registrationLine\n${source.substring(lastBrace)}';
      }
    }

    return PlannedFileEdit(
      relativePath: relPath,
      content: source,
      isNewFile: false,
      summary: 'Register ${methodPascal}UseCase in service_locator.dart',
    );
  }

  List<PlannedFileEdit> _planPresentationEdits(String packageName) {
    return switch (config.state) {
      'cubit' => _planCubitEdits(packageName),
      'bloc' => _planBlocEdits(packageName),
      'riverpod' => _planRiverpodEdits(packageName),
      'getx' => _planGetxEdits(packageName),
      _ => const [],
    };
  }

  List<PlannedFileEdit> _planCubitEdits(String packageName) {
    final edits = <PlannedFileEdit>[];
    final feat = signature.featureName;
    final featPascal = signature.featurePascalName;
    final methodPascal = signature.pascalMethodName;

    // 1. State file
    if (!signature.isVoid) {
      final statePath = p.join(
        'lib',
        'features',
        feat,
        'presentation',
        'cubit',
        '${feat}_state.dart',
      );
      if (File(p.join(projectDir.path, statePath)).existsSync()) {
        final stateSource = _readRelative(statePath);
        final stateName = '${methodPascal}Loaded';
        final stateSnippet = '''
final class $stateName extends ${featPascal}State {
  const $stateName(this.data);

  final ${signature.domainType} data;
}''';
        final updatedState = AstCodeInjector.appendTopLevelDeclaration(
          source: stateSource,
          declarationName: stateName,
          codeSnippet: stateSnippet,
        );
        edits.add(
          PlannedFileEdit(
            relativePath: statePath,
            content: updatedState,
            isNewFile: false,
            summary: 'Add $stateName state class',
          ),
        );
      }
    }

    // 2. Cubit file
    final cubitPath = p.join(
      'lib',
      'features',
      feat,
      'presentation',
      'cubit',
      '${feat}_cubit.dart',
    );
    var cubitSource = _readRelative(cubitPath);

    final String invokeExpr;
    if (!config.leanDomain) {
      cubitSource = _ensureImport(
        cubitSource,
        "import 'package:$packageName/app/di/service_locator.dart';",
      );
      cubitSource = _ensureImport(
        cubitSource,
        "import 'package:$packageName/features/$feat/domain/usecases/${signature.snakeMethodName}_usecase.dart';",
      );
      if (signature.params.isEmpty) {
        invokeExpr = 'await sl<${methodPascal}UseCase>().call()';
      } else {
        invokeExpr =
            'await sl<${methodPascal}UseCase>().call(${methodPascal}UseCaseParams(${signature.namedParamPassThrough}))';
      }
    } else {
      invokeExpr =
          'await _${signature.featureCamelName}Repository.${signature.methodName}(${signature.namedParamPassThrough})';
    }

    final successEmit = signature.isVoid
        ? 'emit(const ${featPascal}Initial())'
        : 'emit(${methodPascal}Loaded(data))';

    final cubitMethod = '''
  Future<void> ${signature.methodName}(${signature.namedParamDeclarations}) async {
    emit(const ${featPascal}Loading());
    try {
      final result = $invokeExpr;
      result.fold(
        (failure) {
          Log.error(failure, ['Error in ${signature.methodName}']);
          emit(${featPascal}Error(failure.message));
        },
        (data) => $successEmit,
      );
    } catch (e, stackTrace) {
      Log.error('Unexpected error in ${signature.methodName}', e, stackTrace);
      emit(${featPascal}Error(e.toString()));
    }
  }''';

    cubitSource = AstCodeInjector.injectMethodIntoClass(
      source: cubitSource,
      className: '${featPascal}Cubit',
      methodName: signature.methodName,
      codeSnippet: cubitMethod,
    );

    edits.add(
      PlannedFileEdit(
        relativePath: cubitPath,
        content: cubitSource,
        isNewFile: false,
        summary: 'Inject ${signature.methodName}() into ${featPascal}Cubit',
      ),
    );
    return edits;
  }

  List<PlannedFileEdit> _planBlocEdits(String packageName) {
    final edits = <PlannedFileEdit>[];
    final feat = signature.featureName;
    final featPascal = signature.featurePascalName;
    final methodPascal = signature.pascalMethodName;

    // 1. Event file
    final eventPath = p.join(
      'lib',
      'features',
      feat,
      'presentation',
      'bloc',
      '${feat}_event.dart',
    );
    final eventSource = _readRelative(eventPath);
    final eventName = '${methodPascal}Event';
    final String eventSnippet;
    if (signature.params.isEmpty) {
      eventSnippet = '''
final class $eventName extends ${featPascal}Event {
  const $eventName();
}''';
    } else {
      final ctorParams = signature.params
          .map((param) => 'required this.${param.name}')
          .join(', ');
      final fields = signature.params
          .map((param) => '  final ${param.type} ${param.name};')
          .join('\n');
      eventSnippet = '''
final class $eventName extends ${featPascal}Event {
  const $eventName({$ctorParams});

$fields
}''';
    }

    final updatedEvent = AstCodeInjector.appendTopLevelDeclaration(
      source: eventSource,
      declarationName: eventName,
      codeSnippet: eventSnippet,
    );
    edits.add(
      PlannedFileEdit(
        relativePath: eventPath,
        content: updatedEvent,
        isNewFile: false,
        summary: 'Add $eventName to ${feat}_event.dart',
      ),
    );

    // 2. State file
    if (!signature.isVoid) {
      final statePath = p.join(
        'lib',
        'features',
        feat,
        'presentation',
        'bloc',
        '${feat}_state.dart',
      );
      if (File(p.join(projectDir.path, statePath)).existsSync()) {
        final stateSource = _readRelative(statePath);
        final stateName = '${methodPascal}Loaded';
        final stateSnippet = '''
final class $stateName extends ${featPascal}State {
  const $stateName(this.data);

  final ${signature.domainType} data;
}''';
        final updatedState = AstCodeInjector.appendTopLevelDeclaration(
          source: stateSource,
          declarationName: stateName,
          codeSnippet: stateSnippet,
        );
        edits.add(
          PlannedFileEdit(
            relativePath: statePath,
            content: updatedState,
            isNewFile: false,
            summary: 'Add $stateName state class',
          ),
        );
      }
    }

    // 3. Bloc file
    final blocPath = p.join(
      'lib',
      'features',
      feat,
      'presentation',
      'bloc',
      '${feat}_bloc.dart',
    );
    var blocSource = _readRelative(blocPath);
    final handlerName = '_on$methodPascal';

    blocSource = AstCodeInjector.injectStatementIntoConstructor(
      source: blocSource,
      className: '${featPascal}Bloc',
      statementSnippet: 'on<$eventName>($handlerName);',
    );

    final String invokeExpr;
    if (!config.leanDomain) {
      blocSource = _ensureImport(
        blocSource,
        "import 'package:$packageName/app/di/service_locator.dart';",
      );
      blocSource = _ensureImport(
        blocSource,
        "import 'package:$packageName/features/$feat/domain/usecases/${signature.snakeMethodName}_usecase.dart';",
      );
      if (signature.params.isEmpty) {
        invokeExpr = 'await sl<${methodPascal}UseCase>().call()';
      } else {
        final eventArgs = signature.params
            .map((param) => '${param.name}: event.${param.name}')
            .join(', ');
        invokeExpr =
            'await sl<${methodPascal}UseCase>().call(${methodPascal}UseCaseParams($eventArgs))';
      }
    } else {
      final eventArgs = signature.params
          .map((param) => '${param.name}: event.${param.name}')
          .join(', ');
      invokeExpr =
          'await _${signature.featureCamelName}Repository.${signature.methodName}($eventArgs)';
    }

    final successEmit = signature.isVoid
        ? 'emit(const ${featPascal}Initial())'
        : 'emit(${methodPascal}Loaded(data))';

    final handlerMethod = '''
  Future<void> $handlerName(
    $eventName event,
    Emitter<${featPascal}State> emit,
  ) async {
    emit(const ${featPascal}Loading());
    try {
      final result = $invokeExpr;
      result.fold(
        (failure) {
          Log.error(failure, ['Error in ${signature.methodName}']);
          emit(${featPascal}Error(failure.message));
        },
        (data) => $successEmit,
      );
    } catch (e, stackTrace) {
      Log.error('Unexpected error in ${signature.methodName}', e, stackTrace);
      emit(${featPascal}Error(e.toString()));
    }
  }''';

    blocSource = AstCodeInjector.injectMethodIntoClass(
      source: blocSource,
      className: '${featPascal}Bloc',
      methodName: handlerName,
      codeSnippet: handlerMethod,
    );

    edits.add(
      PlannedFileEdit(
        relativePath: blocPath,
        content: blocSource,
        isNewFile: false,
        summary:
            'Register $eventName and inject $handlerName() in ${featPascal}Bloc',
      ),
    );
    return edits;
  }

  List<PlannedFileEdit> _planRiverpodEdits(String packageName) {
    final feat = signature.featureName;
    final featPascal = signature.featurePascalName;
    final featCamel = signature.featureCamelName;
    final methodPascal = signature.pascalMethodName;
    final providerPath = p.join(
      'lib',
      'features',
      feat,
      'presentation',
      'providers',
      '${feat}_provider.dart',
    );
    var source = _readRelative(providerPath);

    final String invokeExpr;
    if (!config.leanDomain) {
      source = _ensureImport(
        source,
        "import 'package:$packageName/features/$feat/domain/usecases/${signature.snakeMethodName}_usecase.dart';",
      );
      final useCaseProviderName = '${signature.methodName}UseCase';
      final useCaseProviderSnippet = '''
@riverpod
${methodPascal}UseCase $useCaseProviderName(Ref ref) {
  return ${methodPascal}UseCase(
    ref.watch(${featCamel}RepositoryProvider),
  );
}''';
      source = AstCodeInjector.appendTopLevelDeclaration(
        source: source,
        declarationName: useCaseProviderName,
        codeSnippet: useCaseProviderSnippet,
      );
      invokeExpr = signature.params.isEmpty
          ? 'await ref.read(${useCaseProviderName}Provider).call()'
          : 'await ref.read(${useCaseProviderName}Provider).call(${methodPascal}UseCaseParams(${signature.namedParamPassThrough}))';
    } else {
      invokeExpr =
          'await ref.read(${featCamel}RepositoryProvider).${signature.methodName}(${signature.namedParamPassThrough})';
    }

    final String successBranch;
    if (signature.domainType == '${featPascal}Entity') {
      successBranch = '(data) => AsyncData(data)';
    } else {
      successBranch = '(_) => state';
    }

    final notifierMethod = '''
  Future<void> ${signature.methodName}(${signature.namedParamDeclarations}) async {
    state = const AsyncLoading();
    final result = $invokeExpr;
    state = result.fold(
      (failure) => AsyncError(failure, StackTrace.current),
      $successBranch,
    );
  }''';

    source = AstCodeInjector.injectMethodIntoClass(
      source: source,
      className: '${featPascal}Notifier',
      methodName: signature.methodName,
      codeSnippet: notifierMethod,
    );

    return [
      PlannedFileEdit(
        relativePath: providerPath,
        content: source,
        isNewFile: false,
        summary: 'Add ${signature.methodName}() to ${featPascal}Notifier',
      ),
    ];
  }

  List<PlannedFileEdit> _planGetxEdits(String packageName) {
    final feat = signature.featureName;
    final featPascal = signature.featurePascalName;
    final featCamel = signature.featureCamelName;
    final methodPascal = signature.pascalMethodName;
    final controllerPath = p.join(
      'lib',
      'features',
      feat,
      'presentation',
      'controllers',
      '${feat}_controller.dart',
    );
    var source = _readRelative(controllerPath);

    final String invokeExpr;
    if (!config.leanDomain) {
      source = _ensureImport(
        source,
        "import 'package:$packageName/features/$feat/domain/usecases/${signature.snakeMethodName}_usecase.dart';",
      );
      invokeExpr = signature.params.isEmpty
          ? 'await ${methodPascal}UseCase(get${featPascal}UseCase.repository).call()'
          : 'await ${methodPascal}UseCase(get${featPascal}UseCase.repository).call(${methodPascal}UseCaseParams(${signature.namedParamPassThrough}))';
    } else {
      invokeExpr =
          'await ${featCamel}Repository.${signature.methodName}(${signature.namedParamPassThrough})';
    }

    final successBody = signature.domainType == '${featPascal}Entity'
        ? '''
          state.${featCamel}Data.value = data;
          state.isLoading.value = false;'''
        : '          state.isLoading.value = false;';

    final controllerMethod = '''
  Future<void> ${signature.methodName}(${signature.namedParamDeclarations}) async {
    state.isLoading.value = true;
    try {
      final result = $invokeExpr;
      result.fold(
        (failure) {
          Log.error(failure, ['Error in ${signature.methodName}']);
          state.isLoading.value = false;
        },
        (data) {
$successBody
        },
      );
    } catch (e, stackTrace) {
      Log.error('Unexpected error in ${signature.methodName}', e, stackTrace);
      state.isLoading.value = false;
    }
  }''';

    source = AstCodeInjector.injectMethodIntoClass(
      source: source,
      className: '${featPascal}Controller',
      methodName: signature.methodName,
      codeSnippet: controllerMethod,
    );

    return [
      PlannedFileEdit(
        relativePath: controllerPath,
        content: source,
        isNewFile: false,
        summary:
            'Inject ${signature.methodName}() into ${featPascal}Controller',
      ),
    ];
  }

  PlannedFileEdit? _planTestEdit() {
    final feat = signature.featureName;
    final suffix = switch (config.state) {
      'cubit' => '${feat}_cubit_test.dart',
      'bloc' => '${feat}_bloc_test.dart',
      'riverpod' => '${feat}_provider_test.dart',
      'getx' => '${feat}_controller_test.dart',
      _ => null,
    };
    if (suffix == null) return null;

    final relPath = p.join('test', 'features', feat, suffix);
    final file = File(p.join(projectDir.path, relPath));
    if (!file.existsSync()) return null;

    final source = file.readAsStringSync();
    final groupSnippet = '''
  group('${signature.methodName}', () {
    test('executes ${signature.methodName} successfully', () async {
      // TODO(ai): Stub mock return values and assert expected state emissions.
      expect(true, isTrue);
    });
  });''';

    final updated = AstCodeInjector.appendTestGroupToMain(
      source: source,
      groupName: signature.methodName,
      testGroupSnippet: groupSnippet,
    );

    return PlannedFileEdit(
      relativePath: relPath,
      content: updated,
      isNewFile: false,
      summary: "Append '${signature.methodName}' test group to $suffix",
    );
  }

  static String _ensureImport(String source, String importLine) {
    if (source.contains(importLine)) return source;
    final importMatches =
        RegExp(r'^import\s+[^;]+;\s*$', multiLine: true).allMatches(source);
    if (importMatches.isNotEmpty) {
      final lastMatch = importMatches.last;
      final insertAt = lastMatch.end;
      return '${source.substring(0, insertAt)}\n$importLine${source.substring(insertAt)}';
    }
    return '$importLine\n\n$source';
  }
}
