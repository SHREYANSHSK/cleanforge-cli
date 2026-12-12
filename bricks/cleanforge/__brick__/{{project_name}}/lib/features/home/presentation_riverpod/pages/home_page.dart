{{#is_auto_route}}
import 'package:auto_route/auto_route.dart';
{{/is_auto_route}}
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:{{package_name}}/common/widgets/theme_switch_icon.dart';
import 'package:{{package_name}}/features/home/presentation/providers/home_provider.dart';
import 'package:{{package_name}}/features/home/presentation/widgets/home_widget.dart';

{{#is_auto_route}}
@RoutePage()
{{/is_auto_route}}
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final homeState = ref.watch(homeProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Home Page'),
        leading: const ThemeSwitchIcon(),
      ),
      body: homeState.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => const HomeWidget(),
        data: (_) => const HomeWidget(),
      ),
    );
  }
}
