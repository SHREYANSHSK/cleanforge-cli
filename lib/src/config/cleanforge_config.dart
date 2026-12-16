import 'dart:io';

import 'package:yaml/yaml.dart';

import '../utils/flutter_sdk_manager.dart';
import '../utils/validators.dart';

/// Exception thrown when `cleanforge.yaml` is missing, malformed, or contains
/// unsupported architectural values.
class CleanforgeConfigException implements FormatException {
  /// Creates a [CleanforgeConfigException].
  const CleanforgeConfigException(this.message, {this.source, this.offset});

  @override
  final String message;

  @override
  final Object? source;

  @override
  final int? offset;

  @override
  String toString() => 'CleanforgeConfigException: $message';
}

/// Strongly typed representation of `cleanforge.yaml`.
class CleanforgeConfig {
  /// Creates a [CleanforgeConfig] and validates all enum fields.
  CleanforgeConfig({
    this.org = defaultOrg,
    this.flutterVersion = FlutterSdkManager.defaultFlutterVersion,
    required this.state,
    required this.router,
    required this.http,
    required this.serialization,
    required this.localStorage,
    required this.errorHandling,
    this.leanDomain = false,
    this.generateRules = true,
  }) {
    validate();
  }

  /// Creates a [CleanforgeConfig] from a named preset (`production`,
  /// `riverpod`, or `rapid`).
  factory CleanforgeConfig.fromPreset(
    String preset, {
    String org = defaultOrg,
    String flutterVersion = FlutterSdkManager.defaultFlutterVersion,
  }) {
    return switch (preset) {
      'production' => CleanforgeConfig(
          org: org,
          flutterVersion: flutterVersion,
          state: 'cubit',
          router: 'go_router',
          http: 'dio',
          serialization: 'dart3',
          localStorage: 'none',
          errorHandling: 'result',
          leanDomain: false,
          generateRules: true,
        ),
      'riverpod' => CleanforgeConfig(
          org: org,
          flutterVersion: flutterVersion,
          state: 'riverpod',
          router: 'go_router',
          http: 'dio',
          serialization: 'freezed',
          localStorage: 'none',
          errorHandling: 'result',
          leanDomain: false,
          generateRules: true,
        ),
      'rapid' => CleanforgeConfig(
          org: org,
          flutterVersion: flutterVersion,
          state: 'getx',
          router: 'go_router',
          http: 'dio',
          serialization: 'dart3',
          localStorage: 'none',
          errorHandling: 'result',
          leanDomain: true,
          generateRules: true,
        ),
      _ => throw CleanforgeConfigException(
          'Unknown preset "$preset". '
          'Allowed presets: ${allowedPresets.join(', ')}.',
        ),
    };
  }

  /// Legacy GetX fallback configuration when `cleanforge.yaml` is absent in an
  /// existing project.
  factory CleanforgeConfig.legacyDefaults({
    String org = defaultOrg,
    String flutterVersion = 'system',
    bool leanDomain = false,
  }) {
    return CleanforgeConfig(
      org: org,
      flutterVersion: flutterVersion,
      state: 'getx',
      router: 'go_router',
      http: 'dio',
      serialization: 'dart3',
      localStorage: 'none',
      errorHandling: 'result',
      leanDomain: leanDomain,
      generateRules: true,
    );
  }

  /// Loads and validates a [CleanforgeConfig] from a YAML [file].
  factory CleanforgeConfig.fromYamlFile(File file) {
    if (!file.existsSync()) {
      throw CleanforgeConfigException(
        'Configuration file not found at "${file.path}".',
      );
    }
    final content = file.readAsStringSync();
    return CleanforgeConfig.fromYamlString(content, sourcePath: file.path);
  }

  /// Parses and validates a [CleanforgeConfig] from raw YAML [content].
  factory CleanforgeConfig.fromYamlString(
    String content, {
    String? sourcePath,
  }) {
    final dynamic decoded;
    try {
      decoded = loadYaml(content);
    } on YamlException catch (e) {
      throw CleanforgeConfigException(
        'Failed to parse cleanforge.yaml${sourcePath != null ? ' ($sourcePath)' : ''}: ${e.message}',
      );
    }

    if (decoded is! YamlMap) {
      throw CleanforgeConfigException(
        'Invalid cleanforge.yaml: root document must be a YAML mapping.',
      );
    }

    final org = _readOrg(decoded);

    final flutterVersion = _readString(
      decoded,
      'flutter_version',
      defaultValue: FlutterSdkManager.defaultFlutterVersion,
      allowed: allowedFlutterVersions,
      path: 'flutter_version',
    );

    final archNode = decoded['architecture'];
    if (archNode is! YamlMap) {
      throw const CleanforgeConfigException(
        'Missing or invalid "architecture" section in cleanforge.yaml.',
      );
    }

    final state = _readString(
      archNode,
      'state',
      defaultValue: 'cubit',
      allowed: allowedStates,
      path: 'architecture.state',
    );
    final router = _readString(
      archNode,
      'router',
      defaultValue: 'go_router',
      allowed: allowedRouters,
      path: 'architecture.router',
    );
    final http = _readString(
      archNode,
      'http',
      defaultValue: 'dio',
      allowed: allowedHttps,
      path: 'architecture.http',
    );
    final serialization = _readString(
      archNode,
      'serialization',
      defaultValue: 'dart3',
      allowed: allowedSerializations,
      path: 'architecture.serialization',
    );
    final localStorage = _readString(
      archNode,
      'local_storage',
      defaultValue: 'none',
      allowed: allowedLocalStorages,
      path: 'architecture.local_storage',
    );
    final errorHandling = _readString(
      archNode,
      'error_handling',
      defaultValue: 'result',
      allowed: allowedErrorHandlings,
      path: 'architecture.error_handling',
    );
    final leanDomain = _readBool(
      archNode,
      'lean_domain',
      defaultValue: false,
      path: 'architecture.lean_domain',
    );

    var generateRules = true;
    final aiNode = decoded['ai'];
    if (aiNode != null) {
      if (aiNode is! YamlMap) {
        throw const CleanforgeConfigException(
          'Invalid "ai" section in cleanforge.yaml: expected a mapping.',
        );
      }
      generateRules = _readBool(
        aiNode,
        'generate_rules',
        defaultValue: true,
        path: 'ai.generate_rules',
      );
    }

    return CleanforgeConfig(
      org: org,
      flutterVersion: flutterVersion,
      state: state,
      router: router,
      http: http,
      serialization: serialization,
      localStorage: localStorage,
      errorHandling: errorHandling,
      leanDomain: leanDomain,
      generateRules: generateRules,
    );
  }

  /// Default reverse-domain organization identifier.
  static const defaultOrg = 'com.example';

  /// Supported presets.
  static const allowedPresets = <String>['production', 'riverpod', 'rapid'];

  /// Supported Flutter SDK versions.
  static const allowedFlutterVersions = FlutterSdkManager.supportedVersions;

  /// Supported state management options.
  static const allowedStates = <String>['cubit', 'bloc', 'riverpod', 'getx'];

  /// Supported router options.
  static const allowedRouters = <String>[
    'go_router',
    'auto_route',
  ];

  /// Supported HTTP client options.
  static const allowedHttps = <String>['dio', 'http'];

  /// Supported serialization options.
  static const allowedSerializations = <String>[
    'dart3',
    'freezed',
    'json_serializable',
  ];

  /// Supported local storage options.
  static const allowedLocalStorages = <String>[
    'none',
    'shared_preferences',
    'hive_ce',
  ];

  /// Supported error handling options.
  static const allowedErrorHandlings = <String>['result', 'fpdart'];

  /// Organization identifier in reverse-domain notation (e.g. `'com.example'`).
  final String org;

  /// Pinned Flutter SDK version (`'3.50.2'`, `'3.47.9'`, `'3.44.9'`, or `'system'`).
  final String flutterVersion;

  /// State management library (`cubit | bloc | riverpod | getx`).
  final String state;

  /// Routing library (`go_router | auto_route`).
  final String router;

  /// HTTP client (`dio | http`).
  final String http;

  /// Data model serialization (`dart3 | freezed | json_serializable`).
  final String serialization;

  /// Local storage backend (`none | shared_preferences | hive_ce`).
  final String localStorage;

  /// Error handling strategy (`result | fpdart`).
  final String errorHandling;

  /// Whether to omit domain UseCase classes.
  final bool leanDomain;

  /// Whether to generate AI rules/instructions.
  final bool generateRules;

  /// Whether this stack requires `dart run build_runner build` after edits.
  bool get needsBuildRunner =>
      serialization == 'freezed' ||
      serialization == 'json_serializable' ||
      router == 'auto_route' ||
      state == 'riverpod';

  /// Validates all fields against allowed enum values.
  void validate() {
    if (!isValidOrg(org)) {
      throw CleanforgeConfigException(
        'Invalid value "$org" for "org". '
        'Organization must use reverse-domain notation (e.g., com.example).',
      );
    }
    _ensureAllowed('flutter_version', flutterVersion, allowedFlutterVersions);
    _ensureAllowed('architecture.state', state, allowedStates);
    _ensureAllowed('architecture.router', router, allowedRouters);
    _ensureAllowed('architecture.http', http, allowedHttps);
    _ensureAllowed(
      'architecture.serialization',
      serialization,
      allowedSerializations,
    );
    _ensureAllowed(
      'architecture.local_storage',
      localStorage,
      allowedLocalStorages,
    );
    _ensureAllowed(
      'architecture.error_handling',
      errorHandling,
      allowedErrorHandlings,
    );
  }

  /// Returns a new [CleanforgeConfig] with the specified fields replaced.
  CleanforgeConfig copyWith({
    String? org,
    String? flutterVersion,
    String? state,
    String? router,
    String? http,
    String? serialization,
    String? localStorage,
    String? errorHandling,
    bool? leanDomain,
    bool? generateRules,
  }) {
    return CleanforgeConfig(
      org: org ?? this.org,
      flutterVersion: flutterVersion ?? this.flutterVersion,
      state: state ?? this.state,
      router: router ?? this.router,
      http: http ?? this.http,
      serialization: serialization ?? this.serialization,
      localStorage: localStorage ?? this.localStorage,
      errorHandling: errorHandling ?? this.errorHandling,
      leanDomain: leanDomain ?? this.leanDomain,
      generateRules: generateRules ?? this.generateRules,
    );
  }

  /// Serializes this configuration into a clean, well-commented
  /// `cleanforge.yaml` string.
  String toYamlString() {
    return '''
# CleanForge project configuration
# Persisted by `cleanforge create` and read automatically by `cleanforge feature`.

org: "$org"
flutter_version: "$flutterVersion"

architecture:
  state: $state          # cubit | bloc | riverpod | getx
  router: $router     # go_router | auto_route
  http: $http             # dio | http
  serialization: $serialization  # dart3 | freezed | json_serializable
  local_storage: $localStorage   # none | shared_preferences | hive_ce
  error_handling: $errorHandling # result | fpdart
  lean_domain: $leanDomain

ai:
  generate_rules: $generateRules
''';
  }

  /// Converts every setting into Mason template variables plus derived booleans.
  Map<String, dynamic> toMasonVars() {
    return <String, dynamic>{
      'org': org,
      'flutter_version': flutterVersion,
      'dart_sdk_constraint':
          FlutterSdkManager.dartSdkConstraintFor(flutterVersion),
      'state': state,
      'state_management': state,
      'router': router,
      'http': http,
      'serialization': serialization,
      'local_storage': localStorage,
      'error_handling': errorHandling,
      'lean_domain': leanDomain,
      'generate_rules': generateRules,
      'is_getx': state == 'getx',
      'is_cubit': state == 'cubit',
      'is_bloc': state == 'bloc',
      'is_riverpod': state == 'riverpod',
      'is_bloc_family': state == 'cubit' || state == 'bloc',
      'is_go_router': router == 'go_router',
      'is_auto_route': router == 'auto_route',
      'is_dio': http == 'dio',
      'is_http': http == 'http',
      'is_dart3_serialization': serialization == 'dart3',
      'is_freezed': serialization == 'freezed',
      'is_json_serializable': serialization == 'json_serializable',
      'uses_build_runner': needsBuildRunner,
      'has_local_storage': localStorage != 'none',
      'is_shared_preferences': localStorage == 'shared_preferences',
      'is_hive_ce': localStorage == 'hive_ce',
      'is_result_error': errorHandling == 'result',
      'is_fpdart': errorHandling == 'fpdart',
      'has_domain_usecases': !leanDomain,
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CleanforgeConfig &&
        other.org == org &&
        other.flutterVersion == flutterVersion &&
        other.state == state &&
        other.router == router &&
        other.http == http &&
        other.serialization == serialization &&
        other.localStorage == localStorage &&
        other.errorHandling == errorHandling &&
        other.leanDomain == leanDomain &&
        other.generateRules == generateRules;
  }

  @override
  int get hashCode => Object.hash(
        org,
        flutterVersion,
        state,
        router,
        http,
        serialization,
        localStorage,
        errorHandling,
        leanDomain,
        generateRules,
      );

  static void _ensureAllowed(
    String field,
    String value,
    List<String> allowed,
  ) {
    if (!allowed.contains(value)) {
      throw CleanforgeConfigException(
        'Invalid value "$value" for "$field". '
        'Allowed values: ${allowed.join(', ')}.',
      );
    }
  }

  static String _readOrg(YamlMap map) {
    if (!map.containsKey('org') || map['org'] == null) {
      return defaultOrg;
    }
    final raw = map['org'];
    if (raw is! String) {
      throw CleanforgeConfigException(
        'Invalid type for "org": expected String, got ${raw.runtimeType}.',
      );
    }
    final value = raw.trim();
    if (!isValidOrg(value)) {
      throw CleanforgeConfigException(
        'Invalid value "$value" for "org". '
        'Organization must use reverse-domain notation (e.g., com.example).',
      );
    }
    return value;
  }

  static String _readString(
    YamlMap map,
    String key, {
    required String defaultValue,
    required List<String> allowed,
    required String path,
  }) {
    if (!map.containsKey(key) || map[key] == null) {
      return defaultValue;
    }
    final raw = map[key];
    if (raw is! String) {
      throw CleanforgeConfigException(
        'Invalid type for "$path": expected String, got ${raw.runtimeType}.',
      );
    }
    final value = raw.trim();
    _ensureAllowed(path, value, allowed);
    return value;
  }

  static bool _readBool(
    YamlMap map,
    String key, {
    required bool defaultValue,
    required String path,
  }) {
    if (!map.containsKey(key) || map[key] == null) {
      return defaultValue;
    }
    final raw = map[key];
    if (raw is! bool) {
      throw CleanforgeConfigException(
        'Invalid type for "$path": expected bool, got ${raw.runtimeType}.',
      );
    }
    return raw;
  }
}
