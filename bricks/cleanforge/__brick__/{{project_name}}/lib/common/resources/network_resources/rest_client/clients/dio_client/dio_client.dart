import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:toastification/toastification.dart';
import 'package:{{package_name}}/common/core/utils/logger/app_logger.dart';
import 'package:{{package_name}}/common/resources/network_resources/network_info/network_info.dart';
import 'package:{{package_name}}/common/resources/network_resources/rest_client/clients/dio_client/dio_interceptor.dart';
import 'package:{{package_name}}/common/resources/network_resources/rest_client/rest_client.dart';
{{#has_local_storage}}
import 'package:{{package_name}}/common/resources/storage_resources/local_client.dart';
import 'package:{{package_name}}/common/resources/storage_resources/local_keys.dart';
{{/has_local_storage}}
import 'package:{{package_name}}/common/widgets/toast_message.dart';

class DioClient extends RestClient {
  late final Dio _dio;
  final NetworkInfo networkInfo;
  final _encoder = const JsonEncoder.withIndent('  ');

  DioClient({required this.networkInfo})
      : _dio = Dio(
          BaseOptions(
            baseUrl: dotenv.env['BASE_URL'] ?? '',
            connectTimeout: const Duration(seconds: 10),
            receiveTimeout: const Duration(seconds: 10),
            contentType: 'application/json',
          ),
        ) {
    _dio.interceptors.add(DioInterceptor(this));
  }

  Future<Map<String, String>> _buildAuthHeaders(
    Map<String, String>? headers,
  ) async {
    final result = <String, String>{...?headers};
{{#has_local_storage}}
    final token = await LocalClient.getString(key: LocalKeys.accessToken);
    if (token.isNotEmpty) {
      result.putIfAbsent('Authorization', () => 'Bearer $token');
    }
{{/has_local_storage}}
    return result;
  }

  void logRequest(RequestOptions options) {
    Log.verbose('API Request: ${options.method} ${options.uri}');
  }

  void logResponse(Response<dynamic> response) {
    Log.verbose(
      'API Response (${response.statusCode}) ${response.requestOptions.uri}:\n'
      '${_encoder.convert(response.data)}',
    );
  }

  void logError(DioException err) {
    final response = err.response;
    Log.error(
      'API Error ${err.requestOptions.method} ${err.requestOptions.uri}\n'
      'Status: ${response?.statusCode}\n'
      'Message: ${response?.statusMessage ?? err.message}',
    );
  }

  Future<bool> _ensureConnected() async {
    if (await networkInfo.isConnected()) return true;
    showToastNotification(
      title: 'No Internet',
      body: 'Looks like you are not connected to the internet.',
      messageType: ToastificationType.error,
    );
    return false;
  }

  @override
  Future<dynamic> get(
    String uri, {
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
  }) async {
    if (!await _ensureConnected()) return null;
    try {
      final response = await _dio.get<dynamic>(
        uri,
        queryParameters: queryParameters,
        options: Options(headers: await _buildAuthHeaders(headers)),
      );
      logResponse(response);
      return response.data;
    } on DioException catch (e) {
      logError(e);
      rethrow;
    }
  }

  @override
  Future<dynamic> post(
    String uri, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    String? contentType = 'application/json',
    Map<String, String>? headers,
  }) async {
    if (!await _ensureConnected()) return null;
    try {
      final response = await _dio.post<dynamic>(
        uri,
        data: data,
        queryParameters: queryParameters,
        options: Options(
          contentType: contentType,
          headers: await _buildAuthHeaders(headers),
        ),
      );
      logResponse(response);
      return response.data;
    } on DioException catch (e) {
      logError(e);
      rethrow;
    }
  }

  @override
  Future<dynamic> put(
    String uri, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    String? contentType = 'application/json',
    Map<String, String>? headers,
  }) async {
    if (!await _ensureConnected()) return null;
    try {
      final response = await _dio.put<dynamic>(
        uri,
        data: data,
        queryParameters: queryParameters,
        options: Options(
          contentType: contentType,
          headers: await _buildAuthHeaders(headers),
        ),
      );
      logResponse(response);
      return response.data;
    } on DioException catch (e) {
      logError(e);
      rethrow;
    }
  }

  @override
  Future<dynamic> patch(
    String uri, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
  }) async {
    if (!await _ensureConnected()) return null;
    try {
      final response = await _dio.patch<dynamic>(
        uri,
        data: data,
        queryParameters: queryParameters,
        options: Options(headers: await _buildAuthHeaders(headers)),
      );
      logResponse(response);
      return response.data;
    } on DioException catch (e) {
      logError(e);
      rethrow;
    }
  }

  @override
  Future<dynamic> delete(
    String uri, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
  }) async {
    if (!await _ensureConnected()) return null;
    try {
      final response = await _dio.delete<dynamic>(
        uri,
        data: data,
        queryParameters: queryParameters,
        options: Options(headers: await _buildAuthHeaders(headers)),
      );
      logResponse(response);
      return response.data;
    } on DioException catch (e) {
      logError(e);
      rethrow;
    }
  }

  @override
  Future<dynamic> upload(
    String uri, {
    required Object formData,
    Map<String, dynamic>? queryParameters,
    void Function(int, int)? onSendProgress,
  }) async {
    if (!await _ensureConnected()) return null;
    try {
      final response = await _dio.post<dynamic>(
        uri,
        data: formData,
        queryParameters: queryParameters,
        options: Options(
          contentType: 'multipart/form-data',
          headers: await _buildAuthHeaders(null),
        ),
        onSendProgress: onSendProgress,
      );
      logResponse(response);
      return response.data;
    } on DioException catch (e) {
      logError(e);
      rethrow;
    }
  }
}
