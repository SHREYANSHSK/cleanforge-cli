{{#is_dio}}
import 'package:dio/dio.dart';
{{/is_dio}}
import 'package:{{package_name}}/common/core/utils/errors/exceptions.dart';
import 'package:{{package_name}}/common/core/utils/logger/app_logger.dart';
import 'package:{{package_name}}/common/resources/network_resources/api_endpoints.dart';
import 'package:{{package_name}}/common/resources/network_resources/rest_client/rest_client.dart';
import 'package:{{package_name}}/features/{{feat.snakeCase()}}/data/models/{{feat.snakeCase()}}_model.dart';
import 'package:{{package_name}}/features/{{feat.snakeCase()}}/data/models/{{feat.snakeCase()}}_request_model.dart';
import 'package:{{package_name}}/features/{{feat.snakeCase()}}/domain/entities/{{feat.snakeCase()}}_request_entity.dart';

abstract class {{feat.pascalCase()}}RemoteDataSource {
  Future<{{feat.pascalCase()}}Model> fetch{{feat.pascalCase()}}Data(
    {{feat.pascalCase()}}RequestEntity request,
  );
}

class {{feat.pascalCase()}}RemoteDataSourceImpl
    implements {{feat.pascalCase()}}RemoteDataSource {
  final RestClient _restClient;

  {{feat.pascalCase()}}RemoteDataSourceImpl(this._restClient);

  @override
  Future<{{feat.pascalCase()}}Model> fetch{{feat.pascalCase()}}Data(
    {{feat.pascalCase()}}RequestEntity request,
  ) async {
    try {
      // TODO(ai): Set REST endpoint path, query/body payload, and DTO response parsing.
      final requestModel = {{feat.pascalCase()}}RequestModel.fromEntity(request);
      final response = await _restClient.get(
        APIEndpoints.{{feat.camelCase()}}DataEndPointById(requestModel.id),
      );
      return {{feat.pascalCase()}}Model.fromJson(
        response as Map<String, dynamic>,
      );
{{#is_dio}}
    } on DioException catch (dioError, stackTrace) {
      Log.warning(
        'DioException while fetching {{feat.snakeCase()}} data',
        dioError,
        stackTrace,
      );
      final statusCode = dioError.response?.statusCode ?? -1;
      final message = dioError.response?.data is Map
          ? dioError.response?.data['message']?.toString() ?? dioError.message
          : dioError.message ?? 'Unknown error';
      throw APIException(
        message: message ?? 'Unknown error',
        statusCode: statusCode,
      );
{{/is_dio}}
    } on APIException {
      rethrow;
    } catch (e, stackTrace) {
      Log.warning(
        'Unexpected error while fetching {{feat.snakeCase()}} data',
        e,
        stackTrace,
      );
      throw APIException(message: e.toString(), statusCode: -1);
    }
  }
}