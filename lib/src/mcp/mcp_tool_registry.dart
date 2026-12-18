import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

import '../ai/ai_rules_generator.dart';
import '../ast/ast_code_injector.dart';
import '../ast/method_signature.dart';
import '../commands/create_command.dart';
import '../commands/feature_command.dart';
import '../commands/remove_command.dart';
import '../config/cleanforge_config.dart';
import '../generators/method_slice_generator.dart';
import '../utils/dart_tool_runner.dart';
import '../utils/validators.dart';
import 'mcp_tool_contract.dart';

export 'mcp_tool_contract.dart' show McpToolException;

/// Registry of CleanForge MCP tools, their JSON Schemas, and execution handlers.
class McpToolRegistry implements McpToolHandler {
  /// Creates an [McpToolRegistry].
  const McpToolRegistry();

  /// JSON Schema definitions exposed by `tools/list`.
  @override
  List<Map<String, dynamic>> get toolSchemas => const <Map<String, dynamic>>[
        <String, dynamic>{
          'name': 'inspect_architecture',
          'description':
              'Inspect an existing CleanForge Flutter project: reads pubspec.yaml '
                  'and cleanforge.yaml, lists features under lib/features/, and checks '
                  'which AI rule files are present.',
          'inputSchema': <String, dynamic>{
            'type': 'object',
            'properties': <String, dynamic>{
              'project_path': <String, dynamic>{
                'type': 'string',
                'description':
                    'Path to the Flutter project root. Defaults to the current working directory.',
              },
            },
            'additionalProperties': false,
          },
        },
        <String, dynamic>{
          'name': 'create_project',
          'description':
              'Scaffold a new Clean Architecture Flutter project non-interactively '
                  'with cleanforge.yaml and optional AI agent rule files.',
          'inputSchema': <String, dynamic>{
            'type': 'object',
            'required': <String>['project_name'],
            'properties': <String, dynamic>{
              'project_name': <String, dynamic>{
                'type': 'string',
                'description': 'Snake_case name of the Flutter project.',
              },
              'org': <String, dynamic>{
                'type': 'string',
                'description':
                    'Organization identifier in reverse-domain notation (e.g. com.example).',
              },
              'target_directory': <String, dynamic>{
                'type': 'string',
                'description':
                    'Parent directory where the project folder will be created. Defaults to current directory.',
              },
              'preset': <String, dynamic>{
                'type': 'string',
                'enum': CleanforgeConfig.allowedPresets,
                'description': 'Architecture preset shortcut.',
              },
              'flutter_version': <String, dynamic>{
                'type': 'string',
                'enum': CleanforgeConfig.allowedFlutterVersions,
                'description': 'Flutter SDK version to pin or system.',
              },
              'state': <String, dynamic>{
                'type': 'string',
                'enum': CleanforgeConfig.allowedStates,
                'description': 'State management library.',
              },
              'router': <String, dynamic>{
                'type': 'string',
                'enum': CleanforgeConfig.allowedRouters,
                'description': 'Routing library.',
              },
              'http': <String, dynamic>{
                'type': 'string',
                'enum': CleanforgeConfig.allowedHttps,
                'description': 'HTTP client library.',
              },
              'serialization': <String, dynamic>{
                'type': 'string',
                'enum': CleanforgeConfig.allowedSerializations,
                'description': 'Data model serialization strategy.',
              },
              'local_storage': <String, dynamic>{
                'type': 'string',
                'enum': CleanforgeConfig.allowedLocalStorages,
                'description': 'Local storage backend.',
              },
              'error_handling': <String, dynamic>{
                'type': 'string',
                'enum': CleanforgeConfig.allowedErrorHandlings,
                'description': 'Error handling strategy.',
              },
              'lean_domain': <String, dynamic>{
                'type': 'boolean',
                'description':
                    'Omit UseCase classes for a leaner domain layer.',
              },
              'generate_ai_rules': <String, dynamic>{
                'type': 'boolean',
                'description':
                    'Generate CLAUDE.md, GEMINI.md, Cursor, and Agent Skill files.',
              },
            },
            'additionalProperties': false,
          },
        },
        <String, dynamic>{
          'name': 'generate_feature',
          'description':
              'Scaffold a new Clean Architecture feature slice and wire its '
                  'routes, DI registrations, and API endpoints.',
          'inputSchema': <String, dynamic>{
            'type': 'object',
            'required': <String>['feature_name'],
            'properties': <String, dynamic>{
              'feature_name': <String, dynamic>{
                'type': 'string',
                'description': 'Snake_case name of the feature.',
              },
              'project_path': <String, dynamic>{
                'type': 'string',
                'description':
                    'Path to the Flutter project root. Defaults to the current working directory.',
              },
              'lean': <String, dynamic>{
                'type': 'boolean',
                'description': 'Override lean_domain setting for this feature.',
              },
              'with_tests': <String, dynamic>{
                'type': 'boolean',
                'default': true,
                'description': 'Generate paired unit tests for the feature.',
              },
              'skip_existing': <String, dynamic>{
                'type': 'boolean',
                'default': false,
                'description':
                    'Do not overwrite existing files in the feature directory.',
              },
            },
            'additionalProperties': false,
          },
        },
        <String, dynamic>{
          'name': 'add_method',
          'description':
              'Inject a vertical-slice method across DataSource, Repository, '
                  'UseCase, Presentation, DI, and Tests using package:analyzer AST injection.',
          'inputSchema': <String, dynamic>{
            'type': 'object',
            'required': <String>['feature_name', 'method_name'],
            'properties': <String, dynamic>{
              'feature_name': <String, dynamic>{
                'type': 'string',
                'description': 'Snake_case name of the existing feature.',
              },
              'method_name': <String, dynamic>{
                'type': 'string',
                'description': 'camelCase name of the method to inject.',
              },
              'project_path': <String, dynamic>{
                'type': 'string',
                'description':
                    'Path to the Flutter project root. Defaults to the current working directory.',
              },
              'return_type': <String, dynamic>{
                'type': 'string',
                'default': 'void',
                'description':
                    'Return type of the method (e.g. List<Order>, Order, bool, void).',
              },
              'params': <String, dynamic>{
                'type': 'string',
                'description':
                    'Comma-separated parameters (e.g. "String id, int page").',
              },
              'http_verb': <String, dynamic>{
                'type': 'string',
                'enum': MethodSignature.allowedHttpVerbs,
                'description': 'HTTP verb override.',
              },
              'endpoint': <String, dynamic>{
                'type': 'string',
                'description':
                    'API endpoint path to register in APIEndpoints (e.g. "/orders" or "/orders/{id}").',
              },
              'dry_run': <String, dynamic>{
                'type': 'boolean',
                'default': false,
                'description': 'Preview planned edits without writing to disk.',
              },
            },
            'additionalProperties': false,
          },
        },
        <String, dynamic>{
          'name': 'remove_feature',
          'description':
              'Delete a feature directory and strip all scoped CLEANFORGE '
                  'DI/route/endpoint blocks non-interactively.',
          'inputSchema': <String, dynamic>{
            'type': 'object',
            'required': <String>['feature_name'],
            'properties': <String, dynamic>{
              'feature_name': <String, dynamic>{
                'type': 'string',
                'description': 'Snake_case name of the feature to remove.',
              },
              'project_path': <String, dynamic>{
                'type': 'string',
                'description':
                    'Path to the Flutter project root. Defaults to the current working directory.',
              },
            },
            'additionalProperties': false,
          },
        },
      ];

  /// Dispatches a `tools/call` invocation to the matching handler.
  @override
  Future<String> callTool(
    String name,
    Map<String, dynamic> arguments,
  ) async {
    return _runWithSuppressedStdout(() async {
      switch (name) {
        case 'inspect_architecture':
          return _inspectArchitecture(arguments);
        case 'create_project':
          return _createProject(arguments);
        case 'generate_feature':
          return _generateFeature(arguments);
        case 'add_method':
          return _addMethod(arguments);
        case 'remove_feature':
          return _removeFeature(arguments);
        default:
          throw McpToolException('Unknown tool "$name".');
      }
    });
  }

  /// Ensures no `stdout.write`, `print`, or Mason hook output ever reaches
  /// the real `stdout` reserved for JSON-RPC 2.0 messages.
  Future<T> _runWithSuppressedStdout<T>(Future<T> Function() action) {
    return IOOverrides.runZoned(
      () => runZoned(
        action,
        zoneSpecification: ZoneSpecification(
          print: (self, parent, zone, line) {
            stderr.writeln(line);
          },
        ),
      ),
      stdout: () => stderr,
    );
  }

  Future<String> _inspectArchitecture(Map<String, dynamic> args) async {
    final projectPath =
        _optionalString(args, 'project_path') ?? Directory.current.path;
    final projectDir = Directory(projectPath);
    if (!projectDir.existsSync()) {
      throw McpToolException(
        'Project directory does not exist: "$projectPath".',
      );
    }

    final pubspecFile = File(p.join(projectDir.path, 'pubspec.yaml'));
    if (!pubspecFile.existsSync()) {
      throw McpToolException(
        'Not a valid Dart/Flutter project root. '
        'No pubspec.yaml found in "${projectDir.path}".',
      );
    }

    String? packageName;
    String? packageDescription;
    try {
      final parsedPubspec = loadYaml(pubspecFile.readAsStringSync());
      if (parsedPubspec is YamlMap) {
        packageName = parsedPubspec['name']?.toString();
        packageDescription = parsedPubspec['description']?.toString();
      }
    } catch (e) {
      throw McpToolException('Failed to parse pubspec.yaml: $e');
    }

    final configFile = File(p.join(projectDir.path, 'cleanforge.yaml'));
    Map<String, dynamic>? configMap;
    if (configFile.existsSync()) {
      try {
        final config = CleanforgeConfig.fromYamlFile(configFile);
        configMap = <String, dynamic>{
          'flutter_version': config.flutterVersion,
          'state': config.state,
          'router': config.router,
          'http': config.http,
          'serialization': config.serialization,
          'local_storage': config.localStorage,
          'error_handling': config.errorHandling,
          'lean_domain': config.leanDomain,
          'generate_rules': config.generateRules,
        };
      } on CleanforgeConfigException catch (e) {
        throw McpToolException(e.message);
      }
    }

    final featuresDir = Directory(p.join(projectDir.path, 'lib', 'features'));
    final features = <String>[];
    if (featuresDir.existsSync()) {
      for (final entity in featuresDir.listSync()) {
        if (entity is Directory) {
          features.add(p.basename(entity.path));
        }
      }
      features.sort();
    }

    final aiRules = <String, bool>{
      for (final relPath in AiRulesGenerator.ruleFileRelativePaths)
        relPath: File(p.join(projectDir.path, relPath)).existsSync(),
    };

    return jsonEncode(<String, dynamic>{
      'project_path': projectDir.path,
      'package_name': packageName,
      'description': packageDescription,
      'has_cleanforge_yaml': configMap != null,
      'config': configMap,
      'features': features,
      'ai_rules': aiRules,
    });
  }

  Future<String> _createProject(Map<String, dynamic> args) async {
    final projectName = _requireString(args, 'project_name');
    if (!isValidPackageName(projectName)) {
      throw McpToolException(
        'Invalid project name "$projectName". '
        'Project names must match ^[a-z][a-z0-9_]*\$.',
      );
    }

    final targetDirPath =
        _optionalString(args, 'target_directory') ?? Directory.current.path;
    final targetDir = Directory(targetDirPath);
    if (!targetDir.existsSync()) {
      targetDir.createSync(recursive: true);
    }

    final cliArgs = <String>[
      'create',
      projectName,
      '--no-interactive',
      '--yes',
    ];

    void addOption(String argName, String flagName) {
      final val = _optionalString(args, argName);
      if (val != null) {
        cliArgs.addAll(<String>[flagName, val]);
      }
    }

    addOption('org', '--org');
    addOption('preset', '--preset');
    addOption('flutter_version', '--flutter-version');
    addOption('state', '--state');
    addOption('router', '--router');
    addOption('http', '--http');
    addOption('serialization', '--serialization');
    addOption('local_storage', '--local-storage');
    addOption('error_handling', '--error-handling');

    final leanDomain = _optionalBool(args, 'lean_domain');
    if (leanDomain != null) {
      cliArgs.add(leanDomain ? '--lean' : '--no-lean');
    }

    final generateAiRules = _optionalBool(args, 'generate_ai_rules');
    if (generateAiRules != null) {
      cliArgs.add(generateAiRules ? '--ai-rules' : '--no-ai-rules');
    }

    final logger = _McpBufferedLogger();
    final runner = CommandRunner<int>('cleanforge', '')
      ..addCommand(
        CreateCommand(
          logger: logger,
          isInteractiveTerminal: () => false,
        ),
      );

    final exitCode = await _withWorkingDirectory(
      targetDir,
      () => runner.run(cliArgs),
    );
    if (exitCode != ExitCode.success.code) {
      final detail = logger.errors.isNotEmpty
          ? logger.errors.join('\n')
          : 'create_project failed with exit code $exitCode.';
      throw McpToolException(detail);
    }

    final projectRoot = Directory(p.join(targetDir.path, projectName));
    final configFile = File(p.join(projectRoot.path, 'cleanforge.yaml'));
    final config = CleanforgeConfig.fromYamlFile(configFile);

    final createdFiles = projectRoot
        .listSync(recursive: true)
        .whereType<File>()
        .map((f) => p.relative(f.path, from: projectRoot.path))
        .toList()
      ..sort();

    return jsonEncode(<String, dynamic>{
      'project_path': projectRoot.path,
      'project_name': projectName,
      'stack': <String, dynamic>{
        'flutter_version': config.flutterVersion,
        'state': config.state,
        'router': config.router,
        'http': config.http,
        'serialization': config.serialization,
        'local_storage': config.localStorage,
        'error_handling': config.errorHandling,
        'lean_domain': config.leanDomain,
        'generate_rules': config.generateRules,
      },
      'created_files': createdFiles,
    });
  }

  Future<String> _generateFeature(Map<String, dynamic> args) async {
    final featureName = _requireString(args, 'feature_name');
    if (!isValidSnakeCase(featureName)) {
      throw McpToolException(
        'Invalid feature name "$featureName". '
        'Feature names must be snake_case matching ^[a-z][a-z0-9_]*\$.',
      );
    }

    final projectPath =
        _optionalString(args, 'project_path') ?? Directory.current.path;
    final projectDir = Directory(projectPath);
    if (!isProjectRoot(projectDir)) {
      throw McpToolException(
        'Not a valid Dart/Flutter project root. '
        'No pubspec.yaml found in "${projectDir.path}".',
      );
    }

    final lean = _optionalBool(args, 'lean');
    final withTests = _optionalBool(args, 'with_tests') ?? true;
    final skipExisting = _optionalBool(args, 'skip_existing') ?? false;

    final cliArgs = <String>[
      'feature',
      featureName,
      if (lean != null) lean ? '--lean' : '--no-lean',
      withTests ? '--tests' : '--no-tests',
      if (skipExisting) '--skip-existing',
    ];

    final logger = _McpBufferedLogger();
    final runner = CommandRunner<int>('cleanforge', '')
      ..addCommand(FeatureCommand(logger: logger));

    final exitCode = await _withWorkingDirectory(
      projectDir,
      () => runner.run(cliArgs),
    );
    if (exitCode != ExitCode.success.code) {
      final detail = logger.errors.isNotEmpty
          ? logger.errors.join('\n')
          : 'generate_feature failed with exit code $exitCode.';
      throw McpToolException(detail);
    }

    final createdFiles = <String>[];
    final libFeatureDir =
        Directory(p.join(projectDir.path, 'lib', 'features', featureName));
    if (libFeatureDir.existsSync()) {
      createdFiles.addAll(
        libFeatureDir
            .listSync(recursive: true)
            .whereType<File>()
            .map((f) => p.relative(f.path, from: projectDir.path)),
      );
    }

    final testFeatureDir =
        Directory(p.join(projectDir.path, 'test', 'features', featureName));
    if (testFeatureDir.existsSync()) {
      createdFiles.addAll(
        testFeatureDir
            .listSync(recursive: true)
            .whereType<File>()
            .map((f) => p.relative(f.path, from: projectDir.path)),
      );
    }
    createdFiles.sort();

    final wiredFiles = <String>[];
    for (final rel in <String>[
      p.join('lib', 'routes', 'app_routes.dart'),
      p.join('lib', 'routes', 'app_router.dart'),
      p.join('lib', 'app', 'di', 'service_locator.dart'),
      p.join(
        'lib',
        'common',
        'resources',
        'network_resources',
        'api_endpoints.dart',
      ),
    ]) {
      final file = File(p.join(projectDir.path, rel));
      if (file.existsSync() &&
          file
              .readAsStringSync()
              .contains('// [CLEANFORGE:$featureName:START]')) {
        wiredFiles.add(rel);
      }
    }

    return jsonEncode(<String, dynamic>{
      'project_path': projectDir.path,
      'feature_name': featureName,
      'created_files': createdFiles,
      'wired_files': wiredFiles,
    });
  }

  Future<String> _addMethod(Map<String, dynamic> args) async {
    final featureName = _requireString(args, 'feature_name');
    final methodName = _requireString(args, 'method_name');
    if (!isValidSnakeCase(featureName)) {
      throw McpToolException(
        'Invalid feature name "$featureName". '
        'Feature names must be snake_case matching ^[a-z][a-z0-9_]*\$.',
      );
    }
    if (!isValidCamelCase(methodName)) {
      throw McpToolException(
        'Invalid method name "$methodName". '
        'Method names must be camelCase matching ^[a-z][a-zA-Z0-9]*\$.',
      );
    }

    final projectPath =
        _optionalString(args, 'project_path') ?? Directory.current.path;
    final projectDir = Directory(projectPath);
    if (!isProjectRoot(projectDir)) {
      throw McpToolException(
        'Not a valid Dart/Flutter project root. '
        'No pubspec.yaml found in "${projectDir.path}".',
      );
    }

    final configFile = File(p.join(projectDir.path, 'cleanforge.yaml'));
    if (!configFile.existsSync()) {
      throw McpToolException(
        'No cleanforge.yaml found in "${projectDir.path}". '
        'Run create_project or add a cleanforge.yaml first.',
      );
    }

    final CleanforgeConfig config;
    try {
      config = CleanforgeConfig.fromYamlFile(configFile);
    } on CleanforgeConfigException catch (e) {
      throw McpToolException(e.message);
    }

    final featureDir =
        Directory(p.join(projectDir.path, 'lib', 'features', featureName));
    if (!featureDir.existsSync()) {
      throw McpToolException(
        'Feature "$featureName" not found at "${featureDir.path}".',
      );
    }

    final returnType = _optionalString(args, 'return_type') ?? 'void';
    final rawParams = _optionalString(args, 'params');
    final httpVerb = _optionalString(args, 'http_verb');
    final rawEndpoint = _optionalString(args, 'endpoint');
    final dryRun = _optionalBool(args, 'dry_run') ?? false;

    final MethodSignature signature;
    try {
      signature = MethodSignature(
        featureName: featureName,
        methodName: methodName,
        rawReturnType: returnType,
        rawParams: rawParams,
        httpVerb: httpVerb,
        rawEndpoint: rawEndpoint,
      );
    } on FormatException catch (e) {
      throw McpToolException(e.message);
    }

    final generator = MethodSliceGenerator(
      projectDir: projectDir,
      config: config,
      signature: signature,
    );

    final List<PlannedFileEdit> edits;
    try {
      edits = generator.planEdits();
    } on DuplicateMethodException catch (e) {
      throw McpToolException(e.toString());
    } on StateError catch (e) {
      throw McpToolException(e.message);
    }

    if (dryRun) {
      return jsonEncode(<String, dynamic>{
        'project_path': projectDir.path,
        'feature_name': featureName,
        'method_name': methodName,
        'http_verb': signature.httpVerb,
        'endpoint': signature.endpointPath,
        'api_endpoint_member': signature.apiEndpointMemberName,
        'dry_run': true,
        'planned_edits': edits
            .map(
              (edit) => <String, dynamic>{
                'relative_path': edit.relativePath,
                'is_new_file': edit.isNewFile,
                'summary': edit.summary,
              },
            )
            .toList(),
      });
    }

    final logger = _McpBufferedLogger();
    final writtenPaths = await generator.applyEdits(edits);
    final masonVars = config.toMasonVars();
    if (masonVars['uses_build_runner'] == true) {
      await DartToolRunner.runBuildRunner(projectDir, logger: logger);
    }
    await DartToolRunner.formatFiles(
      writtenPaths,
      workingDirectory: projectDir,
      logger: logger,
    );

    return jsonEncode(<String, dynamic>{
      'project_path': projectDir.path,
      'feature_name': featureName,
      'method_name': methodName,
      'http_verb': signature.httpVerb,
      'endpoint': signature.endpointPath,
      'api_endpoint_member': signature.apiEndpointMemberName,
      'dry_run': false,
      'created_files':
          edits.where((e) => e.isNewFile).map((e) => e.relativePath).toList(),
      'modified_files':
          edits.where((e) => !e.isNewFile).map((e) => e.relativePath).toList(),
    });
  }

  Future<String> _removeFeature(Map<String, dynamic> args) async {
    final featureName = _requireString(args, 'feature_name');
    if (!isValidSnakeCase(featureName)) {
      throw McpToolException(
        'Invalid feature name "$featureName". '
        'Feature names must be snake_case matching ^[a-z][a-z0-9_]*\$.',
      );
    }

    final projectPath =
        _optionalString(args, 'project_path') ?? Directory.current.path;
    final projectDir = Directory(projectPath);
    if (!isProjectRoot(projectDir)) {
      throw McpToolException(
        'Not a valid Dart/Flutter project root. '
        'No pubspec.yaml found in "${projectDir.path}".',
      );
    }

    final logger = _McpBufferedLogger();
    final runner = CommandRunner<int>('cleanforge', '')
      ..addCommand(RemoveCommand(logger: logger));

    final exitCode = await _withWorkingDirectory(
      projectDir,
      () => runner.run(<String>['remove', '--force', featureName]),
    );

    if (exitCode != ExitCode.success.code) {
      final detail = logger.errors.isNotEmpty
          ? logger.errors.join('\n')
          : 'remove_feature failed with exit code $exitCode.';
      throw McpToolException(detail);
    }

    return jsonEncode(<String, dynamic>{
      'project_path': projectDir.path,
      'feature_name': featureName,
      'removed': true,
    });
  }

  Future<T> _withWorkingDirectory<T>(
    Directory targetDir,
    Future<T> Function() action,
  ) async {
    final previous = Directory.current;
    Directory.current = targetDir;
    try {
      return await action();
    } finally {
      Directory.current = previous;
    }
  }

  String _requireString(Map<String, dynamic> args, String key) {
    final value = _optionalString(args, key);
    if (value == null || value.isEmpty) {
      throw McpToolException('Missing required parameter "$key".');
    }
    return value;
  }

  String? _optionalString(Map<String, dynamic> args, String key) {
    final value = args[key];
    if (value == null) return null;
    if (value is! String) {
      throw McpToolException('Parameter "$key" must be a string.');
    }
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  bool? _optionalBool(Map<String, dynamic> args, String key) {
    final value = args[key];
    if (value == null) return null;
    if (value is! bool) {
      throw McpToolException('Parameter "$key" must be a boolean.');
    }
    return value;
  }
}

class _McpBufferedLogger extends Logger {
  _McpBufferedLogger() : super(level: Level.quiet);

  final List<String> errors = <String>[];

  @override
  void err(String? message, {LogStyle? style}) {
    if (message != null && message.isNotEmpty) {
      errors.add(message);
      stderr.writeln('[cleanforge-mcp] $message');
    }
  }
}
