import 'dart:convert';
import 'dart:io';
import 'package:mason/mason.dart';

Future<void> run(HookContext context) async {
  final featureName = (context.vars['feat'] as String?)?.trim() ?? '';
  if (featureName.isEmpty) {
    context.logger.err(
      'Error: feat is missing or empty. Please provide a valid feature name.',
    );
    return;
  }

  var projectName = (context.vars['project_name'] as String?)?.trim() ?? '';
  var state = (context.vars['state'] as String?)?.trim() ??
      (context.vars['state_management'] as String?)?.trim() ??
      '';
  var router = (context.vars['router'] as String?)?.trim() ?? '';
  var http = (context.vars['http'] as String?)?.trim() ?? '';
  var serialization = (context.vars['serialization'] as String?)?.trim() ?? '';
  var localStorage = (context.vars['local_storage'] as String?)?.trim() ?? '';
  var errorHandling = (context.vars['error_handling'] as String?)?.trim() ?? '';
  var leanDomain = context.vars['lean_domain'] as bool?;

  // Read cleanforge.yaml if present.
  final yamlFile = File('cleanforge.yaml');
  if (await yamlFile.exists()) {
    final yamlContent = await yamlFile.readAsString();
    state = state.isNotEmpty ? state : _extractYamlValue(yamlContent, 'state');
    router =
        router.isNotEmpty ? router : _extractYamlValue(yamlContent, 'router');
    http = http.isNotEmpty ? http : _extractYamlValue(yamlContent, 'http');
    serialization = serialization.isNotEmpty
        ? serialization
        : _extractYamlValue(yamlContent, 'serialization');
    localStorage = localStorage.isNotEmpty
        ? localStorage
        : _extractYamlValue(yamlContent, 'local_storage');
    errorHandling = errorHandling.isNotEmpty
        ? errorHandling
        : _extractYamlValue(yamlContent, 'error_handling');
    if (leanDomain == null) {
      final leanStr = _extractYamlValue(yamlContent, 'lean_domain');
      if (leanStr.isNotEmpty) {
        leanDomain = leanStr == 'true';
      }
    }
  }

  // Fallback to .cleanforge/config.json if present.
  try {
    final configFile = File('.cleanforge/config.json');
    if (await configFile.exists()) {
      final config = jsonDecode(await configFile.readAsString())
          as Map<String, dynamic>;
      if (projectName.isEmpty) {
        projectName = (config['project_name'] as String?)?.trim() ?? '';
      }
      if (state.isEmpty) {
        state = (config['state_management'] as String?)?.trim() ?? '';
      }
      if (router.isEmpty) {
        router = (config['router'] as String?)?.trim() ?? '';
      }
      if (http.isEmpty) {
        http = (config['http'] as String?)?.trim() ?? '';
      }
      if (serialization.isEmpty) {
        serialization = (config['serialization'] as String?)?.trim() ?? '';
      }
      if (localStorage.isEmpty) {
        localStorage = (config['local_storage'] as String?)?.trim() ?? '';
      }
      if (errorHandling.isEmpty) {
        errorHandling = (config['error_handling'] as String?)?.trim() ?? '';
      }
      leanDomain ??= config['lean_domain'] as bool?;
    }
  } catch (e) {
    context.logger.warn('Warning reading .cleanforge/config.json: $e');
  }

  // Fallback to pubspec.yaml for project_name.
  if (projectName.isEmpty) {
    final pubspecFile = File('pubspec.yaml');
    if (await pubspecFile.exists()) {
      final pubspecContent = await pubspecFile.readAsString();
      final nameMatch =
          RegExp(r'^name:\s*(.+)$', multiLine: true).firstMatch(pubspecContent);
      if (nameMatch != null) {
        projectName = nameMatch.group(1)!.trim();
      }
    }
  }

  if (projectName.isEmpty) {
    context.logger.err(
      'Error: Could not determine project_name from .cleanforge/config.json or pubspec.yaml.',
    );
    return;
  }

  state = state.isNotEmpty ? state : 'getx';
  router = router.isNotEmpty ? router : 'go_router';
  http = http.isNotEmpty ? http : 'dio';
  serialization = serialization.isNotEmpty ? serialization : 'dart3';
  localStorage = localStorage.isNotEmpty ? localStorage : 'none';
  errorHandling = errorHandling.isNotEmpty ? errorHandling : 'result';
  leanDomain ??= false;

  context.vars['project_name'] = projectName;
  context.vars['package_name'] = projectName;
  context.vars['state'] = state;
  context.vars['state_management'] = state;
  context.vars['router'] = router;
  context.vars['http'] = http;
  context.vars['serialization'] = serialization;
  context.vars['local_storage'] = localStorage;
  context.vars['error_handling'] = errorHandling;
  context.vars['lean_domain'] = leanDomain;

  context.vars['is_getx'] = state == 'getx';
  context.vars['is_cubit'] = state == 'cubit';
  context.vars['is_bloc'] = state == 'bloc';
  context.vars['is_riverpod'] = state == 'riverpod';
  context.vars['is_bloc_family'] = state == 'cubit' || state == 'bloc';
  context.vars['is_go_router'] = router == 'go_router';
  context.vars['is_auto_route'] = router == 'auto_route';
  context.vars['is_dio'] = http == 'dio';
  context.vars['is_http'] = http == 'http';
  context.vars['is_dart3_serialization'] = serialization == 'dart3';
  context.vars['is_freezed'] = serialization == 'freezed';
  context.vars['is_json_serializable'] = serialization == 'json_serializable';
  context.vars['uses_build_runner'] = serialization == 'freezed' ||
      serialization == 'json_serializable' ||
      router == 'auto_route' ||
      state == 'riverpod';
  context.vars['has_local_storage'] = localStorage != 'none';
  context.vars['is_shared_preferences'] = localStorage == 'shared_preferences';
  context.vars['is_hive_ce'] = localStorage == 'hive_ce';
  context.vars['is_result_error'] = errorHandling == 'result';
  context.vars['is_fpdart'] = errorHandling == 'fpdart';
  context.vars['has_domain_usecases'] = !leanDomain;
}

String _extractYamlValue(String yaml, String key) {
  final match = RegExp('^\\s*$key:\\s*([^#\\r\\n]+)', multiLine: true)
      .firstMatch(yaml);
  return match == null ? '' : match.group(1)!.trim();
}
