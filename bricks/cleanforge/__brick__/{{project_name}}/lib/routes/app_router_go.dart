import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:{{package_name}}/app/page_not_found.dart';
import 'package:{{package_name}}/common/core/utils/navigator_observer/app_navigator_observer.dart';
// [CLEANFORGE:home:START]
{{#is_getx}}
import 'package:{{package_name}}/features/home/presentation/bindings/home_binding.dart';
{{/is_getx}}
import 'package:{{package_name}}/features/home/presentation/pages/home_page.dart';
// [CLEANFORGE:home:END]
import 'package:{{package_name}}/routes/app_routes.dart';

class AppRouter {
  AppRouter._();

  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  static final GoRouter router = GoRouter(
    navigatorKey: navigatorKey,
    // [CLEANFORGE:home:START]
    initialLocation: AppRoutes.home,
    // [CLEANFORGE:home:END]
    observers: [AppNavigatorObserver()],
    errorBuilder: (context, state) => const PageNotFound(),
    routes: [
      // [CLEANFORGE:home:START]
      GoRoute(
        path: AppRoutes.home,
        name: AppRoutes.home,
        builder: (context, state) {
{{#is_getx}}
          HomeBinding().dependencies();
{{/is_getx}}
          return const HomePage();
        },
      ),
      // [CLEANFORGE:home:END]
    ],
  );
}
