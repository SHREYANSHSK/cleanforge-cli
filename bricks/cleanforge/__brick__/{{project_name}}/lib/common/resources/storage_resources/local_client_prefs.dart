import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:{{package_name}}/common/core/utils/logger/app_logger.dart';

class LocalClient {
  LocalClient._();

  static SharedPreferencesAsync? _prefs;

  static SharedPreferencesAsync get _instance {
    return _prefs ??= SharedPreferencesAsync();
  }

  static Future<void> init() async {
    _prefs = SharedPreferencesAsync();
  }

  static Future<void> saveValue({
    required String key,
    required dynamic value,
  }) async {
    try {
      if (value is String) {
        await _instance.setString(key, value);
      } else if (value is int) {
        await _instance.setInt(key, value);
      } else if (value is double) {
        await _instance.setDouble(key, value);
      } else if (value is bool) {
        await _instance.setBool(key, value);
      } else if (value is List<String>) {
        await _instance.setStringList(key, value);
      } else {
        await _instance.setString(key, jsonEncode(value));
      }
    } catch (e, stack) {
      Log.error('Error saving value for key: $key', e, stack);
      rethrow;
    }
  }

  static Future<T?> getValue<T>({
    required String key,
    T? defaultValue,
  }) async {
    try {
      Object? value;
      if (T == String) {
        value = await _instance.getString(key);
      } else if (T == int) {
        value = await _instance.getInt(key);
      } else if (T == double) {
        value = await _instance.getDouble(key);
      } else if (T == bool) {
        value = await _instance.getBool(key);
      } else if (T == List<String>) {
        value = await _instance.getStringList(key);
      } else {
        final raw = await _instance.getString(key);
        if (raw != null) {
          final decoded = jsonDecode(raw);
          if (decoded is T) return decoded;
        }
        return defaultValue;
      }
      return (value is T) ? value : defaultValue;
    } catch (e, stack) {
      Log.error('Error getting value for key: $key', e, stack);
      return defaultValue;
    }
  }

  static Future<void> saveString({
    required String key,
    required String value,
  }) =>
      _instance.setString(key, value);

  static Future<String> getString({
    required String key,
    String defaultValue = '',
  }) async =>
      await _instance.getString(key) ?? defaultValue;

  static Future<void> saveBool({
    required String key,
    required bool value,
  }) =>
      _instance.setBool(key, value);

  static Future<bool> getBool({
    required String key,
    bool defaultValue = false,
  }) async =>
      await _instance.getBool(key) ?? defaultValue;

  static Future<void> saveInt({
    required String key,
    required int value,
  }) =>
      _instance.setInt(key, value);

  static Future<int> getInt({
    required String key,
    int defaultValue = 0,
  }) async =>
      await _instance.getInt(key) ?? defaultValue;

  static Future<void> removeValue({required String key}) =>
      _instance.remove(key);

  static Future<bool> hasKey({required String key}) =>
      _instance.containsKey(key);

  static Future<void> clearAll() => _instance.clear();
}
