{{#is_auto_route}}
import 'package:auto_route/auto_route.dart';
{{/is_auto_route}}
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:{{package_name}}/common/widgets/theme_switch_icon.dart';
{{#is_auto_route}}
import 'package:{{package_name}}/features/home/presentation/bindings/home_binding.dart';
{{/is_auto_route}}
import 'package:{{package_name}}/features/home/presentation/controllers/home_controller.dart';
import 'package:{{package_name}}/features/home/presentation/widgets/home_widget.dart';

{{#is_auto_route}}
@RoutePage()
class HomePage extends GetView<HomeController> implements AutoRouteWrapper {
  const HomePage({super.key});

  @override
  Widget wrappedRoute(BuildContext context) {
    HomeBinding().dependencies();
    return this;
  }
{{/is_auto_route}}
{{^is_auto_route}}
class HomePage extends GetView<HomeController> {
  const HomePage({super.key});
{{/is_auto_route}}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Home Page'),
        leading: const ThemeSwitchIcon(),
      ),
      body: Obx(() {
        if (controller.state.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }
        return const HomeWidget();
      }),
    );
  }
}
