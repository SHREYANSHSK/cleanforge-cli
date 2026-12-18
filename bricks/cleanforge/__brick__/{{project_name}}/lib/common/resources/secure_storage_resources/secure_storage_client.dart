import 'package:flutter_secure_storage/flutter_secure_storage.dart';
{{#has_local_storage}}
import 'package:{{package_name}}/common/resources/storage_resources/local_keys.dart';
{{/has_local_storage}}

/// Centralized wrapper around [FlutterSecureStorage] for sensitive credentials.
class SecureStorageClient {
  const SecureStorageClient._();

{{#has_local_storage}}
  static const String _accessTokenKey = LocalKeys.accessToken;
{{/has_local_storage}}
{{^has_local_storage}}
  static const String _accessTokenKey = 'accessToken';
{{/has_local_storage}}
  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  static Future<void> saveAccessToken(String accessToken) =>
      _storage.write(key: _accessTokenKey, value: accessToken);

  static Future<String> getAccessToken() async =>
      await _storage.read(key: _accessTokenKey) ?? '';

  static Future<void> clearAccessToken() =>
      _storage.delete(key: _accessTokenKey);
}
