{{#is_auto_route}}
import 'package:auto_route/auto_route.dart';
{{/is_auto_route}}
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:{{package_name}}/common/widgets/theme_switch_icon.dart';
import 'package:{{package_name}}/features/{{feat.snakeCase()}}/presentation/providers/{{feat.snakeCase()}}_provider.dart';
import 'package:{{package_name}}/features/{{feat.snakeCase()}}/presentation/widgets/{{feat.snakeCase()}}_widget.dart';

{{#is_auto_route}}
@RoutePage()
{{/is_auto_route}}
class {{feat.pascalCase()}}Page extends ConsumerWidget {
  const {{feat.pascalCase()}}Page({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final featureState = ref.watch({{feat.camelCase()}}Provider);

    // TODO(ai): Build UI widgets for initial, loading, loaded, and error states.
    return Scaffold(
      appBar: AppBar(
        title: const Text('{{feat.pascalCase()}}'),
        leading: const ThemeSwitchIcon(),
      ),
      body: featureState.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => const {{feat.pascalCase()}}Widget(),
        data: (_) => const {{feat.pascalCase()}}Widget(),
      ),
    );
  }
}
