import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:toastification/toastification.dart';
import 'package:{{package_name}}/common/core/utils/errors/exceptions.dart';
import 'package:{{package_name}}/common/core/utils/logger/app_logger.dart';
import 'package:{{package_name}}/common/resources/network_resources/network_info/network_info.dart';
import 'package:{{package_name}}/common/resources/network_resources/rest_client/rest_client.dart';
{{#has_local_storage}}
import 'package:{{package_name}}/common/resources/storage_resources/local_client.dart';
import 'package:{{package_name}}/common/resources/storage_resources/local_keys.dart';
{{/has_local_storage}}
import 'package:{{package_name}}/common/widgets/toast_message.dart';

class HttpClient extends RestClient {
  HttpClient({required this.networkInfo, http.Client? client})
      : _client = client ?? http.Client(),
        _baseUrl = dotenv.env['BASE_URL'] ?? '';

  final http.Client _client;
  final NetworkInfo networkInfo;
  final String _baseUrl;

  Uri _buildUri(String uri, Map<String, dynamic>? queryParameters) {
    final base = uri.startsWith('http') ? Uri.parse(uri) : Uri.parse('$_baseUrl$uri');
    if (queryParameters == null || queryParameters.isEmpty) return base;
    return base.replace(
      queryParameters: {
        ...base.queryParameters,
        ...queryParameters.map((k, v) => MapEntry(k, v.toString())),
      },
    );
  }

  Future<Map<String, String>> _buildHeaders(
    Map<String, String>? headers,
    String? contentType,
  ) async {
    final result = <String, String>{
      if (contentType != null) 'Content-Type': contentType,
      ...?headers,
    };
{{#has_local_storage}}
    final token = await LocalClient.getString(key: LocalKeys.accessToken);
    if (token.isNotEmpty) {
      result.putIfAbsent('Authorization', () => 'Bearer $token');
    }
{{/has_local_storage}}
    return result;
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

  dynamic _decodeResponse(http.Response response) {
    Log.verbose('API Response (${response.statusCode}) ${response.request?.url}');
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.isEmpty) return null;
      return jsonDecode(response.body);
    }
    String message = response.reasonPhrase ?? 'Request failed';
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map && decoded['message'] != null) {
        message = decoded['message'].toString();
      }
    } catch (_) {}
    throw APIException(message: message, statusCode: response.statusCode);
  }

  @override
  Future<dynamic> get(
    String uri, {
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
  }) async {
    if (!await _ensureConnected()) return null;
    final target = _buildUri(uri, queryParameters);
    Log.verbose('API Request: GET $target');
    final response = await _client.get(
      target,
      headers: await _buildHeaders(headers, 'application/json'),
    );
    return _decodeResponse(response);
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
    final target = _buildUri(uri, queryParameters);
    Log.verbose('API Request: POST $target');
    final response = await _client.post(
      target,
      headers: await _buildHeaders(headers, contentType),
      body: data != null ? jsonEncode(data) : null,
    );
    return _decodeResponse(response);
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
    final target = _buildUri(uri, queryParameters);
    Log.verbose('API Request: PUT $target');
    final response = await _client.put(
      target,
      headers: await _buildHeaders(headers, contentType),
      body: data != null ? jsonEncode(data) : null,
    );
    return _decodeResponse(response);
  }

  @override
  Future<dynamic> patch(
    String uri, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
  }) async {
    if (!await _ensureConnected()) return null;
    final target = _buildUri(uri, queryParameters);
    Log.verbose('API Request: PATCH $target');
    final response = await _client.patch(
      target,
      headers: await _buildHeaders(headers, 'application/json'),
      body: data != null ? jsonEncode(data) : null,
    );
    return _decodeResponse(response);
  }

  @override
  Future<dynamic> delete(
    String uri, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
  }) async {
    if (!await _ensureConnected()) return null;
    final target = _buildUri(uri, queryParameters);
    Log.verbose('API Request: DELETE $target');
    final response = await _client.delete(
      target,
      headers: await _buildHeaders(headers, 'application/json'),
      body: data != null ? jsonEncode(data) : null,
    );
    return _decodeResponse(response);
  }

  @override
  Future<dynamic> upload(
    String uri, {
    required Object formData,
    Map<String, dynamic>? queryParameters,
    void Function(int, int)? onSendProgress,
  }) async {
    if (!await _ensureConnected()) return null;
    if (formData is! http.MultipartRequest) {
      throw ArgumentError('HttpClient.upload expects an http.MultipartRequest.');
    }
    final headers = await _buildHeaders(null, null);
    formData.headers.addAll(headers);
    final streamed = await _client.send(formData);
    final response = await http.Response.fromStream(streamed);
    return _decodeResponse(response);
  }
}
