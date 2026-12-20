{{#is_fpdart}}
import 'package:fpdart/fpdart.dart';
{{/is_fpdart}}
import 'package:{{package_name}}/common/core/utils/errors/exceptions.dart';
import 'package:{{package_name}}/common/core/utils/errors/failures.dart';
{{#is_result_error}}
import 'package:{{package_name}}/common/core/utils/errors/result.dart';
{{/is_result_error}}
import 'package:{{package_name}}/common/core/utils/logger/app_logger.dart';
import 'package:{{package_name}}/common/core/utils/type_def/type_def.dart';
import 'package:{{package_name}}/features/{{feat.snakeCase()}}/data/datasources/local/{{feat.snakeCase()}}_local_datasource.dart';
import 'package:{{package_name}}/features/{{feat.snakeCase()}}/data/datasources/remote/{{feat.snakeCase()}}_remote_datasource.dart';
import 'package:{{package_name}}/features/{{feat.snakeCase()}}/domain/entities/{{feat.snakeCase()}}_entity.dart';
import 'package:{{package_name}}/features/{{feat.snakeCase()}}/domain/entities/{{feat.snakeCase()}}_request_entity.dart';
import 'package:{{package_name}}/features/{{feat.snakeCase()}}/domain/repositories/{{feat.snakeCase()}}_repository.dart';

class {{feat.pascalCase()}}RepositoryImpl implements {{feat.pascalCase()}}Repository {
  final {{feat.pascalCase()}}RemoteDataSource remoteDataSource;
  final {{feat.pascalCase()}}LocalDataSource localDataSource;

  {{feat.pascalCase()}}RepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
  });

  @override
  ResultFuture<{{feat.pascalCase()}}Entity> get{{feat.pascalCase()}}Data({
    required {{feat.pascalCase()}}RequestEntity request,
  }) async {
    try {
      final model = await remoteDataSource.fetch{{feat.pascalCase()}}Data(request);
      // TODO(ai): Define a constant in LocalKeys before caching feature data.
{{#is_result_error}}
      return Success(model.toEntity());
    } on NoInternetException catch (e) {
      Log.warning('No Internet: ${e.message}');
      return Err(NetworkFailure(e.message));
    } on APIException catch (e) {
      Log.error('API Exception: ${e.message}');
      if (e.isUnauthorized) {
        await localDataSource.clearAll();
        return Err(UnauthorizedFailure(e.message));
      }
      return Err(ServerFailure(e.message, e.statusCode));
    } on StorageException catch (e) {
      Log.error('Storage Exception: ${e.message}');
      return Err(CacheFailure(e.message));
    } catch (e, stackTrace) {
      Log.error(
        'Unexpected error in {{feat.pascalCase()}}RepositoryImpl',
        e,
        stackTrace,
      );
      return Err(ServerFailure(e.toString()));
    }
{{/is_result_error}}
{{#is_fpdart}}
      return Right(model.toEntity());
    } on NoInternetException catch (e) {
      Log.warning('No Internet: ${e.message}');
      return Left(NetworkFailure(e.message));
    } on APIException catch (e) {
      Log.error('API Exception: ${e.message}');
      if (e.isUnauthorized) {
        await localDataSource.clearAll();
        return Left(UnauthorizedFailure(e.message));
      }
      return Left(ServerFailure(e.message, e.statusCode));
    } on StorageException catch (e) {
      Log.error('Storage Exception: ${e.message}');
      return Left(CacheFailure(e.message));
    } catch (e, stackTrace) {
      Log.error(
        'Unexpected error in {{feat.pascalCase()}}RepositoryImpl',
        e,
        stackTrace,
      );
      return Left(ServerFailure(e.toString()));
    }
{{/is_fpdart}}
  }
}