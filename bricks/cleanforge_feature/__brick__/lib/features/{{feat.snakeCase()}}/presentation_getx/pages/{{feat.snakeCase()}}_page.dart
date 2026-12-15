{{#is_auto_route}}
import 'package:auto_route/auto_route.dart';
{{/is_auto_route}}
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:{{package_name}}/common/widgets/theme_switch_icon.dart';
{{#is_auto_route}}
import 'package:{{package_name}}/features/{{feat.snakeCase()}}/presentation/bindings/{{feat.snakeCase()}}_binding.dart';
{{/is_auto_route}}
import 'package:{{package_name}}/features/{{feat.snakeCase()}}/presentation/controllers/{{feat.snakeCase()}}_controller.dart';
import 'package:{{package_name}}/features/{{feat.snakeCase()}}/presentation/widgets/{{feat.snakeCase()}}_widget.dart';

{{#is_auto_route}}
@RoutePage()
class {{feat.pascalCase()}}Page extends GetView<{{feat.pascalCase()}}Controller>
    implements AutoRouteWrapper {
  const {{feat.pascalCase()}}Page({super.key});

  @override
  Widget wrappedRoute(BuildContext context) {
    {{feat.pascalCase()}}Binding().dependencies();
    return this;
  }
{{/is_auto_route}}
{{^is_auto_route}}
class {{feat.pascalCase()}}Page extends GetView<{{feat.pascalCase()}}Controller> {
  const {{feat.pascalCase()}}Page({super.key});
{{/is_auto_route}}

  @override
  Widget build(BuildContext context) {
    // TODO(ai): Build UI widgets for initial, loading, loaded, and error states.
    return Scaffold(
      appBar: AppBar(
        title: const Text('{{feat.pascalCase()}}'),
        leading: const ThemeSwitchIcon(),
      ),
      body: Obx(() {
        if (controller.state.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }
        return const {{feat.pascalCase()}}Widget();
      }),
    );
  }
}
