abstract class RestClient {
  Future<dynamic> get(
    String uri, {
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
  });

  Future<dynamic> post(
    String uri, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    String? contentType = 'application/json',
    Map<String, String>? headers,
  });

  Future<dynamic> put(
    String uri, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    String? contentType = 'application/json',
    Map<String, String>? headers,
  });

  Future<dynamic> patch(
    String uri, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
  });

  Future<dynamic> delete(
    String uri, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
  });

  Future<dynamic> upload(
    String uri, {
    required Object formData,
    Map<String, dynamic>? queryParameters,
    void Function(int, int)? onSendProgress,
  });
}
