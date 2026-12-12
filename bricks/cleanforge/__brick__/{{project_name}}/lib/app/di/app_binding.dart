import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:get/get.dart';
import 'package:{{package_name}}/common/core/theme/theme_controller.dart';
import 'package:{{package_name}}/common/resources/network_resources/network_info/network_info.dart';
{{#is_dio}}
import 'package:{{package_name}}/common/resources/network_resources/rest_client/clients/dio_client/dio_client.dart';
{{/is_dio}}
{{#is_http}}
import 'package:{{package_name}}/common/resources/network_resources/rest_client/clients/http_client/http_client.dart';
{{/is_http}}
import 'package:{{package_name}}/common/resources/network_resources/rest_client/rest_client.dart';

class AppBinding extends Bindings {
  @override
  Future<void> dependencies() async {
    Get.lazyPut<NetworkInfo>(
      () => NetworkInfo(connectivity: Connectivity()),
      fenix: true,
    );

{{#is_dio}}
    Get.lazyPut<RestClient>(
      () => DioClient(networkInfo: Get.find()),
      fenix: true,
    );
{{/is_dio}}
{{#is_http}}
    Get.lazyPut<RestClient>(
      () => HttpClient(networkInfo: Get.find()),
      fenix: true,
    );
{{/is_http}}

    Get.put(ThemeController(), permanent: true);
  }
}
