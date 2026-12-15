{{#is_auto_route}}
import 'package:auto_route/auto_route.dart';
{{/is_auto_route}}
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:{{package_name}}/app/di/service_locator.dart';
import 'package:{{package_name}}/common/widgets/theme_switch_icon.dart';
import 'package:{{package_name}}/features/{{feat.snakeCase()}}/presentation/bloc/{{feat.snakeCase()}}_bloc.dart';
import 'package:{{package_name}}/features/{{feat.snakeCase()}}/presentation/bloc/{{feat.snakeCase()}}_event.dart';
import 'package:{{package_name}}/features/{{feat.snakeCase()}}/presentation/bloc/{{feat.snakeCase()}}_state.dart';
import 'package:{{package_name}}/features/{{feat.snakeCase()}}/presentation/widgets/{{feat.snakeCase()}}_widget.dart';

{{#is_auto_route}}
@RoutePage()
{{/is_auto_route}}
class {{feat.pascalCase()}}Page extends StatelessWidget {
  const {{feat.pascalCase()}}Page({super.key});

  @override
  Widget build(BuildContext context) {
    // TODO(ai): Build UI widgets for initial, loading, loaded, and error states.
    return BlocProvider<{{feat.pascalCase()}}Bloc>(
      create: (_) =>
          sl<{{feat.pascalCase()}}Bloc>()..add(const Fetch{{feat.pascalCase()}}DataEvent()),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('{{feat.pascalCase()}}'),
          leading: const ThemeSwitchIcon(),
        ),
        body: BlocBuilder<{{feat.pascalCase()}}Bloc, {{feat.pascalCase()}}State>(
          builder: (context, state) {
            return switch (state) {
              {{feat.pascalCase()}}Loading() =>
                const Center(child: CircularProgressIndicator()),
              _ => const {{feat.pascalCase()}}Widget(),
            };
          },
        ),
      ),
    );
  }
}
