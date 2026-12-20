import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:{{package_name}}/common/core/utils/errors/exceptions.dart';
import 'package:{{package_name}}/common/core/utils/logger/app_logger.dart';
import 'package:{{package_name}}/common/resources/network_resources/network_info/network_info.dart';
import 'package:{{package_name}}/common/resources/network_resources/rest_client/clients/dio_client/dio_interceptor.dart';
import 'package:{{package_name}}/common/resources/network_resources/rest_client/rest_client.dart';
import 'package:{{package_name}}/common/resources/secure_storage_resources/secure_storage_client.dart';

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
    _dio.interceptors.add(const DioInterceptor());
  }

  Future<Map<String, String>> _buildAuthHeaders(
    Map<String, String>? headers,
  ) async {
    final result = <String, String>{...?headers};
    final token = await SecureStorageClient.getAccessToken();
    if (token.isNotEmpty) {
      result.putIfAbsent('Authorization', () => 'Bearer $token');
    }
    return result;
  }

  void logResponse(Response<dynamic> response) {
    if (!kDebugMode) return;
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

  APIException _mapDioException(DioException err) {
    final statusCode = err.response?.statusCode ?? -1;
    final data = err.response?.data;
    final message = data is Map && data['message'] != null
        ? data['message'].toString()
        : err.response?.statusMessage ?? err.message ?? 'Unknown error';
    return APIException(message: message, statusCode: statusCode);
  }

  Future<void> _ensureConnected() async {
    if (!await networkInfo.isConnected()) {
      throw const NoInternetException();
    }
  }

  @override
  Future<dynamic> get(
    String uri, {
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
  }) async {
    await _ensureConnected();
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
      throw _mapDioException(e);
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
    await _ensureConnected();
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
      throw _mapDioException(e);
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
    await _ensureConnected();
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
      throw _mapDioException(e);
    }
  }

  @override
  Future<dynamic> patch(
    String uri, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
  }) async {
    await _ensureConnected();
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
      throw _mapDioException(e);
    }
  }

  @override
  Future<dynamic> delete(
    String uri, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
  }) async {
    await _ensureConnected();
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
      throw _mapDioException(e);
    }
  }

  @override
  Future<dynamic> upload(
    String uri, {
    required Object formData,
    Map<String, dynamic>? queryParameters,
    void Function(int, int)? onSendProgress,
  }) async {
    await _ensureConnected();
    if (formData is! FormData) {
      throw ArgumentError('DioClient.upload expects a FormData instance.');
    }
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
      throw _mapDioException(e);
    }
  }
}
