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
import 'package:{{package_name}}/features/home/data/datasources/local/home_local_datasource.dart';
import 'package:{{package_name}}/features/home/data/datasources/remote/home_remote_datasource.dart';
import 'package:{{package_name}}/features/home/domain/entities/home_entity.dart';
import 'package:{{package_name}}/features/home/domain/entities/home_request_entity.dart';
import 'package:{{package_name}}/features/home/domain/repositories/home_repository.dart';

class HomeRepositoryImpl implements HomeRepository {
  final HomeRemoteDataSource remoteDataSource;
  final HomeLocalDataSource localDataSource;

  HomeRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
  });

  @override
  ResultFuture<HomeEntity> getHomeData({
    required HomeRequestEntity request,
  }) async {
    try {
      final model = await remoteDataSource.fetchHomeData(request);
      await localDataSource.setUserId(model.id);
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
      Log.error('Unexpected error in HomeRepositoryImpl', e, stackTrace);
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
      Log.error('Unexpected error in HomeRepositoryImpl', e, stackTrace);
      return Left(ServerFailure(e.toString()));
    }
{{/is_fpdart}}
  }
}
