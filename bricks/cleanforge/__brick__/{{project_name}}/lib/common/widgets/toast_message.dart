import 'package:flutter/material.dart';
{{#is_getx}}
import 'package:get/get.dart';
{{/is_getx}}
import 'package:toastification/toastification.dart';
import 'package:{{package_name}}/common/resources/app_resources/app_colors.dart';
import 'package:{{package_name}}/common/resources/app_resources/app_text_styles.dart';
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

  return toastification.show(
    context: targetContext,
    title: Text(title, style: AppTextStyles.interMediumBold),
    description: Text(body, style: AppTextStyles.interNormalRegular),
    autoCloseDuration: const Duration(seconds: 5),
    closeButtonShowType: CloseButtonShowType.onHover,
    dragToClose: true,
    style: ToastificationStyle.fillColored,
    pauseOnHover: true,
    showProgressBar: true,
    backgroundColor: AppColors.white,
    type: messageType ?? ToastificationType.info,
    alignment: Alignment.topRight,
  );
}
