import 'package:flutter/material.dart';
{{#is_getx}}
import 'package:get/get.dart';
{{/is_getx}}
import 'package:toastification/toastification.dart';
{{^is_getx}}
import 'package:{{package_name}}/routes/app_router.dart';
{{/is_getx}}

ToastificationItem showToastNotification({
  required String title,
  required String body,
  ToastificationType? messageType,
  BuildContext? context,
}) {
{{#is_getx}}
  final targetContext = context ?? Get.context;
{{/is_getx}}
{{^is_getx}}
{{#is_go_router}}
  final targetContext = context ?? AppRouter.navigatorKey.currentContext;
{{/is_go_router}}
{{#is_auto_route}}
  final targetContext =
      context ?? AppRouter.instance.navigatorKey.currentContext;
{{/is_auto_route}}
{{/is_getx}}

  final theme = targetContext != null ? Theme.of(targetContext) : null;

  return toastification.show(
    context: targetContext,
    title: Text(title, style: theme?.textTheme.titleMedium),
    description: Text(body, style: theme?.textTheme.bodyMedium),
    autoCloseDuration: const Duration(seconds: 5),
    closeButtonShowType: CloseButtonShowType.onHover,
    dragToClose: true,
    style: ToastificationStyle.fillColored,
    pauseOnHover: true,
    showProgressBar: true,
    backgroundColor: theme?.colorScheme.surface,
    type: messageType ?? ToastificationType.info,
    alignment: Alignment.topRight,
  );
}
