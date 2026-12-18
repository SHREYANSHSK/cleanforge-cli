/// Represents a single method parameter parsed from `--params`.
class ParamSpec {
  /// Creates a [ParamSpec].
  const ParamSpec({
    required this.type,
    required this.name,
  });

  /// Dart type of the parameter (e.g., `String`, `int`, `Map<String, dynamic>`).
  final String type;

  /// Parameter identifier in camelCase (e.g., `userId`).
  final String name;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ParamSpec && other.type == type && other.name == name;
  }

  @override
  int get hashCode => Object.hash(type, name);

  @override
  String toString() => '$type $name';
}

/// Parsed representation of a method to be injected across a feature's
/// vertical slice, including HTTP verb inference and Model/Entity type mapping.
class MethodSignature {
  /// Creates a [MethodSignature] from raw CLI inputs.
  factory MethodSignature({
    required String featureName,
    required String methodName,
    String rawReturnType = 'void',
    String? rawParams,
    String? httpVerb,
    String? rawEndpoint,
  }) {
    final trimmedFeature = featureName.trim();
    final trimmedMethod = methodName.trim();
    final normalizedReturn =
        rawReturnType.trim().isEmpty ? 'void' : rawReturnType.trim();
    final parsedParams = parseParams(rawParams);
    final resolvedVerb = (httpVerb != null && httpVerb.trim().isNotEmpty)
        ? httpVerb.trim().toLowerCase()
        : inferHttpVerb(trimmedMethod);

    final trimmedEndpoint = rawEndpoint?.trim();
    final hasCustomEndpoint =
        trimmedEndpoint != null && trimmedEndpoint.isNotEmpty;
    final defaultEndpoint =
        '/$trimmedFeature/${_camelToSnake(trimmedMethod).replaceAll('_', '-')}';
    final normalizedEndpoint = hasCustomEndpoint
        ? _normalizeEndpointPath(trimmedEndpoint)
        : defaultEndpoint;
    final extractedPathVars = extractPathVariables(normalizedEndpoint);

    return MethodSignature._(
      featureName: trimmedFeature,
      methodName: trimmedMethod,
      rawReturnType: normalizedReturn,
      params: List.unmodifiable(parsedParams),
      httpVerb: resolvedVerb,
      rawEndpoint: hasCustomEndpoint ? trimmedEndpoint : null,
      endpointPath: normalizedEndpoint,
      hasCustomEndpoint: hasCustomEndpoint,
      pathVariables: List.unmodifiable(extractedPathVars),
    );
  }

  const MethodSignature._({
    required this.featureName,
    required this.methodName,
    required this.rawReturnType,
    required this.params,
    required this.httpVerb,
    required this.rawEndpoint,
    required this.endpointPath,
    required this.hasCustomEndpoint,
    required this.pathVariables,
  });

  /// Allowed HTTP verbs for `--http`.
  static const allowedHttpVerbs = <String>[
    'get',
    'post',
    'put',
    'patch',
    'delete',
  ];

  static const _primitiveAndBuiltInTypes = <String>{
    'void',
    'bool',
    'int',
    'double',
    'num',
    'String',
    'dynamic',
    'Object',
    'DateTime',
    'Duration',
    'Uri',
  };

  /// Feature name in `snake_case`.
  final String featureName;

  /// Method name in `camelCase`.
  final String methodName;

  /// Raw return type string provided by the user (e.g., `List<Order>`, `void`).
  final String rawReturnType;

  /// Parsed parameters.
  final List<ParamSpec> params;

  /// Resolved HTTP verb (`get`, `post`, `put`, `patch`, `delete`).
  final String httpVerb;

  /// Raw endpoint string passed via `--endpoint`, or `null` when omitted.
  final String? rawEndpoint;

  /// Normalized API endpoint path (e.g. `/orders/{id}` or `/orders/get-orders`).
  final String endpointPath;

  /// Whether an explicit `--endpoint` value was provided.
  final bool hasCustomEndpoint;

  /// Unique path variable names extracted from [endpointPath] in order
  /// (supports `{id}`, `:id`, `$id`, and `${id}` syntaxes).
  final List<String> pathVariables;

  /// Parameters from [params] that are NOT consumed as path variables in
  /// [endpointPath] (sent as `queryParameters` or `data`).
  List<ParamSpec> get nonPathParams {
    if (pathVariables.isEmpty) return params;
    final pathVarSet = pathVariables.toSet();
    return params.where((p) => !pathVarSet.contains(p.name)).toList();
  }

  /// Method/field identifier inside `APIEndpoints`
  /// (e.g. `getOrderById` -> `getOrderByIdEndPoint`).
  String get apiEndpointMemberName => '${methodName}EndPoint';

  /// [endpointPath] formatted with Dart string interpolation (`$var`).
  String get dartEndpointPath {
    var result = endpointPath;
    result = result.replaceAllMapped(
      RegExp(r'\$\{([a-zA-Z_][a-zA-Z0-9_]*)\}'),
      (m) => '\$${m.group(1)}',
    );
    result = result.replaceAllMapped(
      RegExp(r'\{([a-zA-Z_][a-zA-Z0-9_]*)\}'),
      (m) => '\$${m.group(1)}',
    );
    result = result.replaceAllMapped(
      RegExp(r'(^|(?<!:)/):([a-zA-Z_][a-zA-Z0-9_]*)'),
      (m) => '${m.group(1)}\$${m.group(2)}',
    );
    return result;
  }

  /// Dart member declaration to inject into `APIEndpoints`.
  String get apiEndpointDeclaration {
    if (pathVariables.isEmpty) {
      return "  static const String $apiEndpointMemberName = '$dartEndpointPath';";
    }
    final paramMap = {for (final p in params) p.name: p.type};
    final sigParams = pathVariables.map((v) {
      final type = paramMap[v] ?? 'Object';
      return '$type $v';
    }).join(', ');
    return "  static String $apiEndpointMemberName($sigParams) => '$dartEndpointPath';";
  }

  /// Whether every path variable in [pathVariables] has a matching parameter
  /// declared in [params].
  bool get hasAllPathVariableParams {
    final names = params.map((p) => p.name).toSet();
    return pathVariables.every(names.contains);
  }

  /// Whether the return type is `void`.
  bool get isVoid => rawReturnType == 'void';

  /// Whether the return type is a `List<...>`.
  bool get isList => _extractListInnerType(rawReturnType) != null;

  /// Returns the inner type `T` when [rawReturnType] is `List<T>`, or `null`.
  String? get listInnerType => _extractListInnerType(rawReturnType);

  /// Data-layer return type (e.g., `OrderModel`, `List<OrderModel>`, `bool`).
  String get dataSourceType => _mapType(rawReturnType, toModel: true);

  /// Domain-layer return type (e.g., `OrderEntity`, `List<OrderEntity>`, `bool`).
  String get domainType => _mapType(rawReturnType, toModel: false);

  /// Full `Future<...>` return type for the remote DataSource.
  String get dataSourceReturnType => 'Future<$dataSourceType>';

  /// Whether [domainType] maps to a custom Entity (rather than a primitive).
  bool get returnsEntity =>
      !isVoid && !_isBuiltInOrCollectionOfBuiltIn(rawReturnType);

  /// Whether [dataSourceType] is a `List<...>` of Models.
  bool get isEntityList {
    final inner = _extractListInnerType(rawReturnType);
    return inner != null && !_isBuiltInOrCollectionOfBuiltIn(inner);
  }

  /// Named required parameter list declaration: `{required String userId, required int page}`
  /// or `''` when [params] is empty.
  String get namedParamDeclarations {
    if (params.isEmpty) return '';
    final joined = params.map((p) => 'required ${p.type} ${p.name}').join(', ');
    return '{$joined}';
  }

  /// Named pass-through arguments: `userId: userId, page: page` or `''`.
  String get namedParamPassThrough {
    if (params.isEmpty) return '';
    return params.map((p) => '${p.name}: ${p.name}').join(', ');
  }

  /// Named pass-through from a `params` object: `userId: params.userId, page: params.page`.
  String get useCaseParamsPassThrough {
    if (params.isEmpty) return '';
    return params.map((p) => '${p.name}: params.${p.name}').join(', ');
  }

  /// Method name in `snake_case` (e.g., `getOrders` -> `get_orders`).
  String get snakeMethodName => _camelToSnake(methodName);

  /// Method name in `kebab-case` (e.g., `getOrders` -> `get-orders`).
  String get kebabMethodName => snakeMethodName.replaceAll('_', '-');

  /// Method name in `PascalCase` (e.g., `getOrders` -> `GetOrders`).
  String get pascalMethodName =>
      '${methodName[0].toUpperCase()}${methodName.substring(1)}';

  /// Feature name in `PascalCase` (e.g., `order_items` -> `OrderItems`).
  String get featurePascalName => _snakeToPascal(featureName);

  /// Feature name in `camelCase` (e.g., `order_items` -> `orderItems`).
  String get featureCamelName {
    final pascal = featurePascalName;
    return '${pascal[0].toLowerCase()}${pascal.substring(1)}';
  }

  /// Infers an HTTP verb from a camelCase [methodName].
  static String inferHttpVerb(String methodName) {
    final lower = methodName.trim();
    final prefixMatch = RegExp(r'^([a-z]+)').firstMatch(lower);
    final prefix = prefixMatch?.group(1) ?? '';

    if (const {'get', 'fetch', 'load', 'find', 'search', 'list'}
        .contains(prefix)) {
      return 'get';
    }
    if (const {'create', 'add', 'post', 'submit', 'register', 'send'}
        .contains(prefix)) {
      return 'post';
    }
    if (const {'update', 'edit', 'save'}.contains(prefix)) {
      return 'put';
    }
    if (prefix == 'patch') {
      return 'patch';
    }
    if (const {'delete', 'remove', 'cancel'}.contains(prefix)) {
      return 'delete';
    }
    return 'get';
  }

  /// Parses `--params` (e.g., `"String userId, int page"`) into [ParamSpec]s.
  static List<ParamSpec> parseParams(String? rawParams) {
    if (rawParams == null || rawParams.trim().isEmpty) {
      return const [];
    }

    final segments = _splitTopLevelCommas(rawParams);
    final specs = <ParamSpec>[];

    for (final segment in segments) {
      final trimmed = segment.trim();
      if (trimmed.isEmpty) continue;

      final lastSpace = _findLastTopLevelSpace(trimmed);
      if (lastSpace <= 0 || lastSpace == trimmed.length - 1) {
        throw FormatException(
          'Invalid parameter "$trimmed". Expected "<Type> <name>".',
        );
      }
      final type = trimmed.substring(0, lastSpace).trim();
      final name = trimmed.substring(lastSpace + 1).trim();
      if (type.isEmpty || name.isEmpty) {
        throw FormatException(
          'Invalid parameter "$trimmed". Expected "<Type> <name>".',
        );
      }
      specs.add(ParamSpec(type: type, name: name));
    }
    return specs;
  }

  static List<String> _splitTopLevelCommas(String input) {
    final result = <String>[];
    var angleDepth = 0;
    var parenDepth = 0;
    var start = 0;

    for (var i = 0; i < input.length; i++) {
      final ch = input[i];
      if (ch == '<') {
        angleDepth++;
      } else if (ch == '>' && angleDepth > 0) {
        angleDepth--;
      } else if (ch == '(') {
        parenDepth++;
      } else if (ch == ')' && parenDepth > 0) {
        parenDepth--;
      } else if (ch == ',' && angleDepth == 0 && parenDepth == 0) {
        result.add(input.substring(start, i));
        start = i + 1;
      }
    }
    result.add(input.substring(start));
    return result;
  }

  static int _findLastTopLevelSpace(String input) {
    var angleDepth = 0;
    var parenDepth = 0;
    var lastSpace = -1;

    for (var i = 0; i < input.length; i++) {
      final ch = input[i];
      if (ch == '<') {
        angleDepth++;
      } else if (ch == '>' && angleDepth > 0) {
        angleDepth--;
      } else if (ch == '(') {
        parenDepth++;
      } else if (ch == ')' && parenDepth > 0) {
        parenDepth--;
      } else if (ch == ' ' && angleDepth == 0 && parenDepth == 0) {
        lastSpace = i;
      }
    }
    return lastSpace;
  }

  static String? _extractListInnerType(String type) {
    final trimmed = type.trim();
    if (trimmed.startsWith('List<') && trimmed.endsWith('>')) {
      return trimmed.substring(5, trimmed.length - 1).trim();
    }
    return null;
  }

  static bool _isBuiltInOrCollectionOfBuiltIn(String type) {
    var core = type.trim();
    if (core.endsWith('?')) {
      core = core.substring(0, core.length - 1).trim();
    }
    if (_primitiveAndBuiltInTypes.contains(core)) return true;
    if (core.startsWith('Map<') || core.startsWith('Set<')) return true;
    final listInner = _extractListInnerType(core);
    if (listInner != null) {
      return _isBuiltInOrCollectionOfBuiltIn(listInner);
    }
    return false;
  }

  static String _mapType(String rawType, {required bool toModel}) {
    final trimmed = rawType.trim();
    if (trimmed.endsWith('?')) {
      final inner = trimmed.substring(0, trimmed.length - 1).trim();
      return '${_mapType(inner, toModel: toModel)}?';
    }

    final listInner = _extractListInnerType(trimmed);
    if (listInner != null) {
      return 'List<${_mapType(listInner, toModel: toModel)}>';
    }

    if (_primitiveAndBuiltInTypes.contains(trimmed) ||
        trimmed.startsWith('Map<') ||
        trimmed.startsWith('Set<')) {
      return trimmed;
    }

    if (toModel) {
      if (trimmed.endsWith('Model')) return trimmed;
      if (trimmed.endsWith('Entity')) {
        return '${trimmed.substring(0, trimmed.length - 6)}Model';
      }
      return '${trimmed}Model';
    } else {
      if (trimmed.endsWith('Entity')) return trimmed;
      if (trimmed.endsWith('Model')) {
        return '${trimmed.substring(0, trimmed.length - 5)}Entity';
      }
      return '${trimmed}Entity';
    }
  }

  /// Extracts ordered unique path variable names from [endpointPath].
  ///
  /// Supports `{var}`, `:var`, `${var}`, and `$var` placeholders.
  static List<String> extractPathVariables(String endpointPath) {
    final vars = <String>[];
    final seen = <String>{};
    final pattern = RegExp(
      r'\{([a-zA-Z_][a-zA-Z0-9_]*)\}'
      r'|\$\{([a-zA-Z_][a-zA-Z0-9_]*)\}'
      r'|\$([a-zA-Z_][a-zA-Z0-9_]*)'
      r'|(?:^|(?<!:)/):([a-zA-Z_][a-zA-Z0-9_]*)',
    );
    for (final match in pattern.allMatches(endpointPath)) {
      final name =
          match.group(1) ?? match.group(2) ?? match.group(3) ?? match.group(4);
      if (name != null && seen.add(name)) {
        vars.add(name);
      }
    }
    return vars;
  }

  static String _normalizeEndpointPath(String raw) {
    final trimmed = raw.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    return trimmed.startsWith('/') ? trimmed : '/$trimmed';
  }

  static String _camelToSnake(String input) {
    return input
        .replaceAllMapped(
          RegExp(r'([a-z0-9])([A-Z])'),
          (m) => '${m.group(1)}_${m.group(2)}',
        )
        .toLowerCase();
  }

  static String _snakeToPascal(String input) {
    return input
        .split('_')
        .where((s) => s.isNotEmpty)
        .map((s) => '${s[0].toUpperCase()}${s.substring(1)}')
        .join();
  }
}
