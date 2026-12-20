/// Example usage of `cleanforge_cli` for scaffolding and evolving a
/// Clean Architecture Flutter project.
///
/// Full generated project reference:
/// https://github.com/SHREYANSHSK/CleanForge-example
///
/// Install globally:
/// ```sh
/// dart pub global activate cleanforge_cli
/// ```
///
/// Run this script to print the end-to-end command workflow:
/// ```sh
/// dart run example/example.dart
/// ```
library;

void main() {
  const projectName = 'my_app';
  const org = 'com.acme';

  print('CleanForge CLI — End-to-End Example Workflow');
  print('Full reference repo: https://github.com/SHREYANSHSK/CleanForge-example');
  print('');

  print('1. Scaffold a new Clean Architecture Flutter project:');
  print('   cleanforge create $projectName --preset production --org $org --no-interactive');
  print('');

  print('2. Or scaffold with a custom stack:');
  print('   cleanforge create $projectName \\');
  print('     --no-interactive \\');
  print('     --org $org \\');
  print('     --state bloc \\');
  print('     --router auto_route \\');
  print('     --http dio \\');
  print('     --serialization freezed \\');
  print('     --local-storage hive_ce \\');
  print('     --error-handling fpdart');
  print('');

  print('3. Generate a full feature slice (data, domain, presentation, tests):');
  print('   cd $projectName');
  print('   cleanforge feature orders');
  print('   cleanforge feature payments --dry-run');
  print('');

  print('4. Inject a new vertical-slice method via AST across all layers:');
  print('   cleanforge method orders getOrders \\');
  print('     --return "List<OrderEntity>" \\');
  print('     --params "int page" \\');
  print('     --endpoint "/orders"');
  print('');
  print('   cleanforge method orders getOrderById \\');
  print('     --return "OrderEntity" \\');
  print('     --params "String id" \\');
  print('     --endpoint "/orders/{id}" \\');
  print('     --http get');
  print('');

  print('5. Remove a feature cleanly (including scoped DI/router/endpoint blocks):');
  print('   cleanforge remove home --force');
  print('');

  print('6. Sync AI agent rules and install MCP configs:');
  print('   cleanforge sync-rules --force');
  print('   cleanforge mcp install');
}
