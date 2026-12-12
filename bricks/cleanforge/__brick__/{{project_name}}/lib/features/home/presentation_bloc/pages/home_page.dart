{{#is_auto_route}}
import 'package:auto_route/auto_route.dart';
{{/is_auto_route}}
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:{{package_name}}/app/di/service_locator.dart';
import 'package:{{package_name}}/common/widgets/theme_switch_icon.dart';
import 'package:{{package_name}}/features/home/presentation/bloc/home_bloc.dart';
import 'package:{{package_name}}/features/home/presentation/bloc/home_event.dart';
import 'package:{{package_name}}/features/home/presentation/bloc/home_state.dart';
import 'package:{{package_name}}/features/home/presentation/widgets/home_widget.dart';

{{#is_auto_route}}
@RoutePage()
{{/is_auto_route}}
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<HomeBloc>(
      create: (_) => sl<HomeBloc>()..add(const FetchHomeDataEvent()),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Home Page'),
          leading: const ThemeSwitchIcon(),
        ),
        body: BlocBuilder<HomeBloc, HomeState>(
          builder: (context, state) {
            return switch (state) {
              HomeLoading() => const Center(child: CircularProgressIndicator()),
              _ => const HomeWidget(),
            };
          },
        ),
      ),
    );
  }
}
