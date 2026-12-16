import 'package:{{package_name}}/common/core/utils/errors/exceptions.dart';
import 'package:{{package_name}}/common/core/utils/logger/app_logger.dart';
{{#has_local_storage}}
import 'package:{{package_name}}/common/resources/storage_resources/local_client.dart';
import 'package:{{package_name}}/common/resources/storage_resources/local_keys.dart';
{{/has_local_storage}}

abstract class {{feat.pascalCase()}}LocalDataSource {
  Future<void> cacheData(String key, String value);
  Future<void> clearAll();
}

class {{feat.pascalCase()}}LocalDataSourceImpl
    implements {{feat.pascalCase()}}LocalDataSource {
{{^has_local_storage}}
  final Map<String, String> _memoryCache = <String, String>{};
{{/has_local_storage}}

  // TODO(ai): Define cache key constants in LocalKeys (lib/common/resources/storage_resources/local_keys.dart) and serialize/deserialize {{feat.pascalCase()}}Model.
  @override
  Future<void> cacheData(String key, String value) async {
    try {
{{#has_local_storage}}
      await LocalClient.saveString(key: key, value: value);
{{/has_local_storage}}
{{^has_local_storage}}
      _memoryCache[key] = value;
{{/has_local_storage}}
      Log.info('{{feat.pascalCase()}} data cached successfully');
    } catch (e, stackTrace) {
      Log.error('Error caching {{feat.snakeCase()}} data', e, stackTrace);
      throw const StorageException(
        message: 'Failed to cache {{feat.snakeCase()}} data',
      );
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
      Log.info('{{feat.pascalCase()}} local data cleared');
    } catch (e, stackTrace) {
      Log.error('Error clearing {{feat.snakeCase()}} local data', e, stackTrace);
      throw const StorageException(
        message: 'Failed to clear {{feat.snakeCase()}} local data',
      );
    }
  }
}