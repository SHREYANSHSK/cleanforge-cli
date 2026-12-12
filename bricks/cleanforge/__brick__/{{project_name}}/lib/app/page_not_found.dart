import 'package:flutter/material.dart';
import 'package:{{package_name}}/common/resources/app_resources/app_strings.dart';
{{#is_auto_route}}
import 'package:auto_route/auto_route.dart';
{{/is_auto_route}}

{{#is_auto_route}}
@RoutePage()
{{/is_auto_route}}
class PageNotFound extends StatelessWidget {
  const PageNotFound({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(),
      body: Center(
        child: Text(
          AppStrings.pageNotFound,
          style: Theme.of(context).textTheme.displayLarge,
        ),
      ),
    );
  }
}
