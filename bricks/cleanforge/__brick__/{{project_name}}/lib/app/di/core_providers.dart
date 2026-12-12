import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:{{package_name}}/common/resources/network_resources/network_info/network_info.dart';
{{#is_dio}}
import 'package:{{package_name}}/common/resources/network_resources/rest_client/clients/dio_client/dio_client.dart';
{{/is_dio}}
{{#is_http}}
import 'package:{{package_name}}/common/resources/network_resources/rest_client/clients/http_client/http_client.dart';
{{/is_http}}
import 'package:{{package_name}}/common/resources/network_resources/rest_client/rest_client.dart';

part 'core_providers.g.dart';

@Riverpod(keepAlive: true)
NetworkInfo networkInfo(Ref ref) {
  return NetworkInfo(connectivity: Connectivity());
}

@Riverpod(keepAlive: true)
RestClient restClient(Ref ref) {
  final info = ref.watch(networkInfoProvider);
{{#is_dio}}
  return DioClient(networkInfo: info);
{{/is_dio}}
{{#is_http}}
  return HttpClient(networkInfo: info);
{{/is_http}}
}
