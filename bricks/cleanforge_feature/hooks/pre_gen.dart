import 'dart:convert';
import 'dart:io';
import 'package:mason/mason.dart';

Future<void> run(HookContext context) async {
  final featureName = (context.vars['feat'] as String?)?.trim() ?? '';
  final overrideProjectName = (context.vars['project_name'] as String?)?.trim();
  final overrideStateManagement =
      (context.vars['state_management'] as String?)?.trim() ??
          (context.vars['state'] as String?)?.trim();

  // Validate feat
  if (featureName.isEmpty) {
    context.logger.err(
        'Error: feat is missing or empty. Please provide a valid feature name using --feat or interactive prompt.');
    return;
  }

  String projectName = '';
  String stateManagement = '';

  // Try reading .cleanforge/config.json if present
  try {
    final configFile = File('.cleanforge/config.json');
    if (await configFile.exists()) {
      final configContent = await configFile.readAsString();
      final config = jsonDecode(configContent) as Map<String, dynamic>;
      projectName = (config['project_name'] as String?)?.trim() ?? '';
      stateManagement = (config['state_management'] as String?)?.trim() ?? '';
    }
  } catch (e) {
    context.logger.warn('Warning reading .cleanforge/config.json: $e');
  }

  // Fallback to pubspec.yaml for project_name if still empty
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

  // Apply overrides if provided
  projectName = overrideProjectName?.isNotEmpty == true
      ? overrideProjectName!
      : projectName;
  stateManagement = overrideStateManagement?.isNotEmpty == true
      ? overrideStateManagement!
      : (stateManagement.isNotEmpty ? stateManagement : 'getx');

  if (projectName.isEmpty) {
    context.logger.err(
        'Error: Could not determine project_name from .cleanforge/config.json or pubspec.yaml.');
    return;
  }

  /// Update context.vars for template rendering
  context.vars['project_name'] = projectName;
  context.vars['package_name'] = projectName;
  context.vars['state_management'] = stateManagement;

  context.logger.info('Pre-gen: Using project_name: $projectName');
  context.logger.info('Pre-gen: Using state_management: $stateManagement');
}
