import 'package:mason/mason.dart';

void showHelpMessage(HookContext context) {
  final mode = context.vars['mode'] as String?;
  final isNewProject = mode == 'new_project';
  final projectName = (context.vars['project_name'] as String?)?.trim() ?? '';
  final state = context.vars['state'] as String? ?? 'cubit';
  final router = context.vars['router'] as String? ?? 'go_router';
  final http = context.vars['http'] as String? ?? 'dio';
  final serialization = context.vars['serialization'] as String? ?? 'dart3';
  final localStorage = context.vars['local_storage'] as String? ?? 'none';
  final errorHandling = context.vars['error_handling'] as String? ?? 'result';
  final leanDomain = context.vars['lean_domain'] as bool? ?? false;

  final title = isNewProject
      ? 'Project "${projectName.isEmpty ? 'your project' : projectName}" created'
      : 'CleanForge added to your project';
  final changeDirectory =
      isNewProject && projectName.isNotEmpty ? '  • cd $projectName\n' : '';

  context.logger.success('\n✨ $title successfully! ✨\n');

  context.logger.info('''

📦 Generated configuration:
  • State management: $state
  • Router: $router
  • HTTP client: $http
  • Serialization: $serialization
  • Local storage: $localStorage
  • Error handling: $errorHandling
  • Domain use cases: ${leanDomain ? 'omitted (lean mode)' : 'included'}
  • Project settings are saved in cleanforge.yaml.

🚀 Next steps:
$changeDirectory  • Add a feature: cleanforge feature my_feature
  • Add a method: cleanforge method my_feature getItems --endpoint "/items/{id}" --params "String id"
  • Sync AI agent rules: cleanforge sync-rules
  • Remove a feature: cleanforge remove my_feature
  • Review the starter feature in lib/features/home.
  • Reuse AppRoutes, APIEndpoints, AppColors, AppSizes, AppGaps, and Theme.of(context).textTheme.
  • Offline HTTP calls throw NoInternetException (mapped to NetworkFailure); Log is guarded by kDebugMode.
  • Keep Cubit/Bloc/Controllers UI-free (emit states; trigger toasts from listeners).

📚 Help and examples:
  • CLI documentation: https://github.com/SHREYANSHSK/cleanforge-cli
  • Example project: https://github.com/SHREYANSHSK/CleanForge-example
  • Report issues: https://github.com/SHREYANSHSK/cleanforge-cli/issues

Happy coding! 🚀
''');
}
