import 'package:mason/mason.dart';

void showFeatureHelpMessage(HookContext context, String featureName) {
  final state = context.vars['state'] as String? ?? 'getx';
  final router = context.vars['router'] as String? ?? 'go_router';
  final leanDomain = context.vars['lean_domain'] as bool? ?? false;
  final usesBuildRunner = context.vars['uses_build_runner'] as bool? ?? false;

  final wiringDetails = <String>[
    'Presentation files use the $state stack.',
    'When present, lib/routes/app_routes.dart and app_router.dart are updated for $router.',
    if (state == 'cubit' || state == 'bloc')
      'When present, lib/app/di/service_locator.dart gets the DI registrations.',
    if (state == 'getx' && router == 'go_router')
      'A GetX binding is added to the GoRouter route.',
    'When present, api_endpoints.dart gets a feature endpoint helper.',
    if (leanDomain)
      'Domain use cases are omitted because lean mode is enabled.',
    if (usesBuildRunner)
      'build_runner is used for generated code when available.',
  ];

  context.logger.info('''

📁 Feature files:
  • lib/features/$featureName/
  • Data sources, models, repository, domain, and presentation layers are generated.
${wiringDetails.map((detail) => '  • $detail').join('\n')}
  • Settings come from cleanforge.yaml; without it, legacy GetX defaults are used.

🚀 Next steps:
  • Search for `// TODO(ai):` anchors to implement domain, data, and UI logic.
  • Review the generated files, tests, APIEndpoints, and AppRoutes wiring.
  • Add a method: cleanforge method $featureName getItems --endpoint "/$featureName/{id}" --params "String id"
  • Reuse AppRoutes constants for navigation and APIEndpoints helpers for network calls.
  • Define cache keys in LocalKeys and trigger toasts from UI listeners (not Cubit/Bloc/Controller).
  • Add another feature: cleanforge feature another_feature
  • Remove this feature: cleanforge remove $featureName
    (add --force to skip the confirmation prompt)

📚 Help and examples:
  • CLI documentation: https://github.com/SHREYANSHSK/cleanforge-cli
  • Example project: https://github.com/SHREYANSHSK/CleanForge-example
  • Report issues: https://github.com/SHREYANSHSK/cleanforge-cli/issues

Happy coding! 🚀
''');
}
