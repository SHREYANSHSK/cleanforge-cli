import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
{{#is_getx}}
import 'package:get/get.dart';
{{/is_getx}}
import 'package:toastification/toastification.dart';
{{#is_getx}}
import 'package:{{package_name}}/app/di/app_binding.dart';
{{/is_getx}}
import 'package:{{package_name}}/common/core/theme/theme.dart';
import 'package:{{package_name}}/common/core/theme/theme_controller.dart';
import 'package:{{package_name}}/common/resources/app_resources/app_sizes.dart';
{{#is_auto_route}}
import 'package:{{package_name}}/common/core/utils/navigator_observer/app_navigator_observer.dart';
{{/is_auto_route}}
import 'package:{{package_name}}/routes/app_router.dart';


class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    {{#is_getx}}
{{#is_auto_route}}
    final routerConfig = AppRouter.instance.config(
      navigatorObservers: () => <NavigatorObserver>[AppNavigatorObserver()],
    );
{{/is_auto_route}}
{{/is_getx}}
    return ToastificationWrapper(
      child: ScreenUtilInit(
        designSize: AppSizes.designSize,
        useInheritedMediaQuery: true,
        minTextAdapt: true,
        splitScreenMode: true,
        builder: (context, child) {
{{#is_getx}}
          return Obx(
            () => GetMaterialApp.router(
              title: '{{package_name}}',
              initialBinding: AppBinding(),
{{#is_go_router}}
              routerDelegate: AppRouter.router.routerDelegate,
              routeInformationParser: AppRouter.router.routeInformationParser,
              routeInformationProvider:
                  AppRouter.router.routeInformationProvider,
{{/is_go_router}}
{{#is_auto_route}}
              routeInformationParser: routerConfig.routeInformationParser,
              routeInformationProvider: routerConfig.routeInformationProvider,
              routerDelegate: routerConfig.routerDelegate,
              backButtonDispatcher: routerConfig.backButtonDispatcher,
{{/is_auto_route}}
              useInheritedMediaQuery: true,
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              themeMode: ThemeController.currentTheme.value,
            ),
          );
{{/is_getx}}
{{^is_getx}}
          return ValueListenableBuilder<ThemeMode>(
            valueListenable: ThemeController.currentTheme,
            builder: (context, themeMode, _) {
              return MaterialApp.router(
                title: '{{package_name}}',
{{#is_go_router}}
                routerConfig: AppRouter.router,
{{/is_go_router}}
{{#is_auto_route}}
                routerConfig: AppRouter.instance.config(
                  navigatorObservers: () => [AppNavigatorObserver()],
                ),
{{/is_auto_route}}
                theme: AppTheme.lightTheme,
                darkTheme: AppTheme.darkTheme,
                themeMode: themeMode,
              );
            },
          );
{{/is_getx}}
        },
      ),
    );
  }
}
