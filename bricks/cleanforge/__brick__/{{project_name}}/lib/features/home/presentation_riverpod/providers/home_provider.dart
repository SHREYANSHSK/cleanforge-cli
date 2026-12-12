import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:{{package_name}}/app/di/core_providers.dart';
import 'package:{{package_name}}/features/home/data/datasources/local/home_local_datasource.dart';
import 'package:{{package_name}}/features/home/data/datasources/remote/home_remote_datasource.dart';
import 'package:{{package_name}}/features/home/data/repositories/home_repository_impl.dart';
import 'package:{{package_name}}/features/home/domain/entities/home_entity.dart';
import 'package:{{package_name}}/features/home/domain/entities/home_request_entity.dart';
import 'package:{{package_name}}/features/home/domain/repositories/home_repository.dart';
{{#has_domain_usecases}}
import 'package:{{package_name}}/features/home/domain/usecases/home_usecase.dart';
{{/has_domain_usecases}}

part 'home_provider.g.dart';

@riverpod
HomeRemoteDataSource homeRemoteDataSource(Ref ref) {
  return HomeRemoteDataSourceImpl(ref.watch(restClientProvider));
}

@riverpod
HomeLocalDataSource homeLocalDataSource(Ref ref) {
  return HomeLocalDataSourceImpl();
}

@riverpod
HomeRepository homeRepository(Ref ref) {
  return HomeRepositoryImpl(
    remoteDataSource: ref.watch(homeRemoteDataSourceProvider),
    localDataSource: ref.watch(homeLocalDataSourceProvider),
  );
}

{{#has_domain_usecases}}
@riverpod
GetHomeUseCase getHomeUseCase(Ref ref) {
  return GetHomeUseCase(ref.watch(homeRepositoryProvider));
}
{{/has_domain_usecases}}

@riverpod
class HomeNotifier extends _$HomeNotifier {
  @override
  FutureOr<HomeEntity?> build() async {
    return null;
  }

  Future<void> fetchHomeData() async {
    state = const AsyncLoading();
    final request = HomeRequestEntity(id: '1');
{{#has_domain_usecases}}
    final result = await ref
        .read(getHomeUseCaseProvider)
        .call(GetHomeDataUseCaseParams(request: request));
{{/has_domain_usecases}}
{{^has_domain_usecases}}
    final result =
        await ref.read(homeRepositoryProvider).getHomeData(request: request);
{{/has_domain_usecases}}
    state = result.fold(
      (failure) => AsyncError(failure, StackTrace.current),
      (data) => AsyncData(data),
    );
  }
}
