import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageClient {
  SecureStorageClient._();

  static const String _accessTokenKey = 'accessToken';
  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  static Future<void> saveAccessToken(String accessToken) =>
      _storage.write(key: _accessTokenKey, value: accessToken);

  static Future<String> getAccessToken() async =>
      await _storage.read(key: _accessTokenKey) ?? '';

  static Future<void> clearAccessToken() =>
      _storage.delete(key: _accessTokenKey);
}
