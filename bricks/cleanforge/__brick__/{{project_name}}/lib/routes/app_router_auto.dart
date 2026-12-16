import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
// [CLEANFORGE:home:START]
import 'package:{{package_name}}/features/home/presentation/pages/home_page.dart';
// [CLEANFORGE:home:END]
import 'package:{{package_name}}/app/page_not_found.dart';
import 'package:{{package_name}}/routes/app_routes.dart';

part 'app_router.gr.dart';

@AutoRouterConfig(replaceInRouteName: 'Page,Route')
class AppRouter extends RootStackRouter {
  AppRouter._();

  static final AppRouter instance = AppRouter._();

  @override
  List<AutoRoute> get routes => [
        // [CLEANFORGE:home:START]
        AutoRoute(
          page: HomeRoute.page,
          path: AppRoutes.home,
          initial: true,
        ),
        // [CLEANFORGE:home:END]
        AutoRoute(page: RouteNotFound.page, path: AppRoutes.pageNotFound),
      ];
}
