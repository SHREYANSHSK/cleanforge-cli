import 'package:{{package_name}}/common/core/utils/errors/exceptions.dart';
import 'package:{{package_name}}/common/core/utils/logger/app_logger.dart';
{{#has_local_storage}}
import 'package:{{package_name}}/common/resources/storage_resources/local_client.dart';
import 'package:{{package_name}}/common/resources/storage_resources/local_keys.dart';
{{/has_local_storage}}

abstract class HomeLocalDataSource {
  Future<void> setAccessToken(String accessToken);
  Future<void> setUserId(String userId);
  Future<void> clearAll();
}

class HomeLocalDataSourceImpl implements HomeLocalDataSource {
{{^has_local_storage}}
  final Map<String, String> _memoryCache = <String, String>{};
{{/has_local_storage}}

  @override
  Future<void> setAccessToken(String accessToken) async {
    try {
{{#has_local_storage}}
      await LocalClient.saveString(
        key: LocalKeys.accessToken,
        value: accessToken,
      );
{{/has_local_storage}}
{{^has_local_storage}}
      _memoryCache['accessToken'] = accessToken;
{{/has_local_storage}}
      Log.info('Access token saved successfully');
    } catch (e, stackTrace) {
      Log.error('Error saving access token', e, stackTrace);
      throw const StorageException(message: 'Failed to save access token');
    }
  }

  @override
  Future<void> setUserId(String userId) async {
    try {
{{#has_local_storage}}
      await LocalClient.saveString(
        key: LocalKeys.userId,
        value: userId,
      );
{{/has_local_storage}}
{{^has_local_storage}}
      _memoryCache['userId'] = userId;
{{/has_local_storage}}
      Log.info('User ID saved successfully');
    } catch (e, stackTrace) {
      Log.error('Error saving user ID', e, stackTrace);
      throw const StorageException(message: 'Failed to save user ID');
    }
  }

  @override
  Future<void> clearAll() async {
    try {
{{#has_local_storage}}
      await LocalClient.clearAll();
{{/has_local_storage}}
{{^has_local_storage}}
      _memoryCache.clear();
{{/has_local_storage}}
      Log.info('Local data cleared successfully');
    } catch (e, stackTrace) {
      Log.error('Error clearing local data', e, stackTrace);
      throw const StorageException(message: 'Failed to clear local data');
    }
  }
}
