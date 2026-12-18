import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:mason_logger/mason_logger.dart';
import 'package:path/path.dart' as p;

import '../ast/ast_code_injector.dart';
import '../ast/method_signature.dart';
import '../config/cleanforge_config.dart';
import '../generators/method_slice_generator.dart';
import '../utils/dart_tool_runner.dart';
import '../utils/validators.dart';

/// {@template method_command}
/// `cleanforge method <feature_name> <method_name>` command that injects a
/// vertical-slice method across Data, Domain, Presentation, DI, and Tests
/// using `package:analyzer` AST offset injection.
/// {@endtemplate}
class MethodCommand extends Command<int> {
  /// {@macro method_command}
  MethodCommand({
    required Logger logger,
    bool Function()? isInteractiveTerminal,
  })  : _logger = logger,
        _isInteractiveTerminal =
            isInteractiveTerminal ?? (() => stdin.hasTerminal) {
    argParser
      ..addOption(
        'return',
        abbr: 'r',
        help:
            'Return type of the method (e.g. List<Order>, Order, bool, void).',
      )
      ..addOption(
        'params',
        abbr: 'p',
        help: 'Comma-separated parameters (e.g. "String userId, int page").',
      )
      ..addOption(
        'http',
        help: 'HTTP verb override (get, post, put, patch, delete).',
        allowed: MethodSignature.allowedHttpVerbs,
      )
      ..addOption(
        'endpoint',
        abbr: 'e',
        help:
            'API endpoint path added to APIEndpoints (e.g. "/orders" or "/orders/{id}"). '
            'Supports {var}, :var, and \$var path variables.',
      )
      ..addFlag(
        'dry-run',
        negatable: false,
        help: 'Preview planned AST edits without writing to disk.',
      )
      ..addFlag(
        'interactive',
        negatable: true,
        defaultsTo: true,
        help: 'Prompt for return type when --return is omitted.',
      );
  }

  final Logger _logger;
  final bool Function() _isInteractiveTerminal;

  @override
  String get name => 'method';

  @override
  String get description =>
      'Add a vertical-slice method across Data, Domain, Presentation, and Tests.';

  @override
  String get invocation =>
      'cleanforge method <feature_name> <method_name> [options]';

  @override
  Future<int> run() async {
    final projectDir = Directory.current;
    if (!isProjectRoot(projectDir)) {
      _logger.err(
        'Not a valid Dart/Flutter project root. '
        'No pubspec.yaml found in "${projectDir.path}".',
      );
      return ExitCode.usage.code;
    }

    final configFile = File(p.join(projectDir.path, 'cleanforge.yaml'));
    if (!configFile.existsSync()) {
      _logger.err(
        'No cleanforge.yaml found in "${projectDir.path}". '
        'Run `cleanforge create` or add a cleanforge.yaml first.',
      );
      return ExitCode.config.code;
    }

    final CleanforgeConfig config;
    try {
      config = CleanforgeConfig.fromYamlFile(configFile);
    } on CleanforgeConfigException catch (e) {
      _logger.err(e.message);
      return ExitCode.config.code;
    }

    final results = argResults!;
    if (results.rest.length < 2) {
      usageException(
        'Missing required arguments: <feature_name> <method_name>.',
      );
    }

    final featureName = results.rest[0].trim();
    final methodName = results.rest[1].trim();

    if (!isValidSnakeCase(featureName)) {
      _logger.err(
        'Invalid feature name "$featureName". '
        'Feature names must be snake_case matching ^[a-z][a-z0-9_]*\$.',
      );
      return ExitCode.usage.code;
    }

    if (!isValidCamelCase(methodName)) {
      _logger.err(
        'Invalid method name "$methodName". '
        'Method names must be camelCase matching ^[a-z][a-zA-Z0-9]*\$.',
      );
      return ExitCode.usage.code;
    }

    final featureDir =
        Directory(p.join(projectDir.path, 'lib', 'features', featureName));
    if (!featureDir.existsSync()) {
      _logger.err(
        'Feature "$featureName" not found at "${featureDir.path}". '
        'Scaffold it first with `cleanforge feature $featureName`.',
      );
      return ExitCode.usage.code;
    }

    var rawReturnType = (results['return'] as String?)?.trim();
    if (rawReturnType == null || rawReturnType.isEmpty) {
      if (results['interactive'] == true && _isInteractiveTerminal()) {
        rawReturnType = _logger.prompt(
          'Return type (e.g. List<Order>, bool, void) \n (Note:- Dont include Entity/Model it will resolved automatically):',
          defaultValue: 'void',
        );
      } else {
        rawReturnType = 'void';
      }
    }

    var rawEndpoint = (results['endpoint'] as String?)?.trim();
    if ((rawEndpoint == null || rawEndpoint.isEmpty) &&
        !results.wasParsed('endpoint') &&
        results['interactive'] == true &&
        _isInteractiveTerminal()) {
      rawEndpoint = _logger
          .prompt(
            'API endpoint path (optional, e.g. /orders or /orders/{id}):',
            defaultValue: '',
          )
          .trim();
    }

    final rawParams = results['params'] as String?;
    final httpVerb = results['http'] as String?;
    final dryRun = results['dry-run'] as bool;

    final MethodSignature signature;
    try {
      signature = MethodSignature(
        featureName: featureName,
        methodName: methodName,
        rawReturnType: rawReturnType,
        rawParams: rawParams,
        httpVerb: httpVerb,
        rawEndpoint: rawEndpoint,
      );
    } on FormatException catch (e) {
      _logger.err(e.message);
      return ExitCode.usage.code;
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
      _logger.err(e.toString());
      return ExitCode.software.code;
    } on StateError catch (e) {
      _logger.err(e.message);
      return ExitCode.software.code;
    }

    if (dryRun) {
      _logger.info(
        'Dry run preview for `${signature.featureName}.${signature.methodName}` '
        '(HTTP ${signature.httpVerb.toUpperCase()}, endpoint: ${signature.endpointPath}):',
      );
      for (final edit in edits) {
        final badge = edit.isNewFile
            ? lightGreen.wrap('[CREATE]')
            : lightCyan.wrap('[UPDATE]');
        _logger.info('  $badge ${edit.relativePath} — ${edit.summary}');
      }
      return ExitCode.success.code;
    }

    final progress = _logger.progress(
      'Injecting ${signature.methodName} into ${signature.featureName}...',
    );
    try {
      final writtenPaths = await generator.applyEdits(edits);

      final masonVars = config.toMasonVars();
      if (masonVars['uses_build_runner'] == true) {
        await DartToolRunner.runBuildRunner(projectDir, logger: _logger);
      }
      await DartToolRunner.formatFiles(
        writtenPaths,
        workingDirectory: projectDir,
        logger: _logger,
      );

      progress.complete(
        'Injected ${signature.methodName} across ${writtenPaths.length} file(s)',
      );
      for (final edit in edits) {
        final action = edit.isNewFile ? 'Created' : 'Updated';
        _logger.info('  $action ${edit.relativePath}');
      }
      return ExitCode.success.code;
    } catch (e, stackTrace) {
      progress.fail('Failed to inject ${signature.methodName}');
      _logger.err('$e');
      _logger.detail('$stackTrace');
      return ExitCode.software.code;
    }
  }
}
