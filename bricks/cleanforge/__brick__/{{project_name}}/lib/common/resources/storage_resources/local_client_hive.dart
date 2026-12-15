import 'dart:convert';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:{{package_name}}/common/core/utils/logger/app_logger.dart';

class LocalClient {
  LocalClient._();

  static const String _boxName = 'cleanforge_storage';
  static Box<dynamic>? _box;

  static Box<dynamic> get _instance {
    final box = _box;
    if (box == null || !box.isOpen) {
      throw StateError(
          'LocalClient.init() must be called before accessing storage.');
    }
    return box;
  }

  static Future<void> init() async {
    await Hive.initFlutter();
    _box = await Hive.openBox<dynamic>(_boxName);
  }

  static Future<void> saveValue({
    required String key,
    required dynamic value,
  }) async {
    try {
      if (value is String ||
          value is int ||
          value is double ||
          value is bool ||
          value is List<String>) {
        await _instance.put(key, value);
      } else {
        await _instance.put(key, jsonEncode(value));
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
      final value = _instance.get(key);
      if (value is T) return value;
      if (value is String) {
        try {
          final decoded = jsonDecode(value);
          if (decoded is T) return decoded;
        } catch (_) {}
      }
      return defaultValue;
    } catch (e, stack) {
      Log.error('Error getting value for key: $key', e, stack);
      return defaultValue;
    }
  }

  static Future<void> saveString({
    required String key,
    required String value,
  }) =>
      _instance.put(key, value);

  static Future<String> getString({
    required String key,
    String defaultValue = '',
  }) async =>
      (_instance.get(key) as String?) ?? defaultValue;

  static Future<void> saveBool({
    required String key,
    required bool value,
  }) =>
      _instance.put(key, value);

  static Future<bool> getBool({
    required String key,
    bool defaultValue = false,
  }) async =>
      (_instance.get(key) as bool?) ?? defaultValue;

  static Future<void> saveInt({
    required String key,
    required int value,
  }) =>
      _instance.put(key, value);

  static Future<int> getInt({
    required String key,
    int defaultValue = 0,
  }) async =>
      (_instance.get(key) as int?) ?? defaultValue;

  static Future<void> removeValue({required String key}) =>
      _instance.delete(key);

  static Future<bool> hasKey({required String key}) async =>
      _instance.containsKey(key);

  static Future<void> clearAll() => _instance.clear();
}
