import 'package:dio/dio.dart';
import 'dio_client.dart';

class DioInterceptor extends Interceptor {
  final DioClient client;

  DioInterceptor(this.client);

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.headers.putIfAbsent('content-type', () => 'application/json');
    client.logRequest(options);
    super.onRequest(options, handler);
  }
}
