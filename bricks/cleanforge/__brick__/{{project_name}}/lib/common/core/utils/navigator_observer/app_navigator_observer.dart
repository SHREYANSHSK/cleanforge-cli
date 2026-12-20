import 'package:flutter/material.dart';
import 'package:{{package_name}}/common/core/utils/logger/app_logger.dart';

/// Tracks active navigation routes by instance identity and logs transitions in debug builds.
class AppNavigatorObserver extends NavigatorObserver {
  final List<Route<dynamic>> _routeStack = <Route<dynamic>>[];

  /// Unmodifiable snapshot of named routes currently on the navigation stack.
  List<String> get navigationPath => List<String>.unmodifiable(
        _routeStack
            .map((route) => route.settings.name)
            .whereType<String>(),
      );

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    _routeStack.add(route);
    Log.debug(
      'Pushed Route: ${route.settings.name}\n'
      'Previous Route: ${previousRoute?.settings.name ?? "NA"}\n'
      'Navigation Path: ${navigationPath.join(' -> ')}',
    );
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    _routeStack.remove(route);
    Log.debug(
      'Popped Route: ${route.settings.name}\n'
      'Current Route: ${previousRoute?.settings.name ?? "NA"}\n'
      'Navigation Path: ${navigationPath.join(' -> ')}',
    );
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    final oldIndex = oldRoute != null ? _routeStack.indexOf(oldRoute) : -1;
    if (oldIndex != -1) {
      if (newRoute != null) {
        _routeStack[oldIndex] = newRoute;
      } else {
        _routeStack.removeAt(oldIndex);
      }
    } else if (newRoute != null) {
      _routeStack.add(newRoute);
    }
    Log.debug(
      'Replaced Route: ${oldRoute?.settings.name} with ${newRoute?.settings.name}\n'
      'Navigation Path: ${navigationPath.join(' -> ')}',
    );
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didRemove(route, previousRoute);
    _routeStack.remove(route);
    Log.debug(
      'Removed Route: ${route.settings.name}\n'
      'Previous Route: ${previousRoute?.settings.name ?? "NA"}\n'
      'Navigation Path: ${navigationPath.join(' -> ')}',
    );
  }

  @override
  void didStartUserGesture(
    Route<dynamic> route,
    Route<dynamic>? previousRoute,
  ) {
    super.didStartUserGesture(route, previousRoute);
    Log.debug('User started a gesture on route: ${route.settings.name}');
  }

  @override
  void didStopUserGesture() {
    super.didStopUserGesture();
    Log.debug('User stopped a gesture');
  }
}
