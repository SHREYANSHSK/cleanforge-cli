import 'package:dio/dio.dart';
import 'package:{{package_name}}/common/core/utils/logger/app_logger.dart';

/// Interceptor that attaches default JSON headers and logs outgoing requests.
class DioInterceptor extends Interceptor {
  const DioInterceptor();

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.headers.putIfAbsent('content-type', () => 'application/json');
    Log.verbose('API Request: ${options.method} ${options.uri}');
    super.onRequest(options, handler);
  }
}
