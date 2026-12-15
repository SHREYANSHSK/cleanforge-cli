import 'package:{{package_name}}/common/core/utils/type_def/type_def.dart';
import 'package:{{package_name}}/common/core/utils/use_cases/use_cases.dart';
import 'package:{{package_name}}/features/home/domain/entities/home_entity.dart';
import 'package:{{package_name}}/features/home/domain/entities/home_request_entity.dart';
import 'package:{{package_name}}/features/home/domain/repositories/home_repository.dart';

class GetHomeUseCase
    implements UseCaseWithParams<HomeEntity, GetHomeDataUseCaseParams> {
  final HomeRepository repository;

  GetHomeUseCase(this.repository);

  @override
  ResultFuture<HomeEntity> call(GetHomeDataUseCaseParams params) async {
    return repository.getHomeData(request: params.request);
  }
}

class GetHomeDataUseCaseParams {
  final HomeRequestEntity request;

  GetHomeDataUseCaseParams({required this.request});
}
