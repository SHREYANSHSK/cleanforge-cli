import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:get_it/get_it.dart';
import 'package:{{package_name}}/common/core/theme/theme_controller.dart';
import 'package:{{package_name}}/common/resources/network_resources/network_info/network_info.dart';
{{#is_dio}}
import 'package:{{package_name}}/common/resources/network_resources/rest_client/clients/dio_client/dio_client.dart';
{{/is_dio}}
{{#is_http}}
import 'package:{{package_name}}/common/resources/network_resources/rest_client/clients/http_client/http_client.dart';
{{/is_http}}
import 'package:{{package_name}}/common/resources/network_resources/rest_client/rest_client.dart';
// [CLEANFORGE:home:START]
import 'package:{{package_name}}/features/home/data/datasources/local/home_local_datasource.dart';
import 'package:{{package_name}}/features/home/data/datasources/remote/home_remote_datasource.dart';
import 'package:{{package_name}}/features/home/data/repositories/home_repository_impl.dart';
import 'package:{{package_name}}/features/home/domain/repositories/home_repository.dart';
{{#has_domain_usecases}}
import 'package:{{package_name}}/features/home/domain/usecases/home_usecase.dart';
{{/has_domain_usecases}}
{{#is_cubit}}
import 'package:{{package_name}}/features/home/presentation/cubit/home_cubit.dart';
{{/is_cubit}}
{{#is_bloc}}
import 'package:{{package_name}}/features/home/presentation/bloc/home_bloc.dart';
{{/is_bloc}}
// [CLEANFORGE:home:END]

final GetIt sl = GetIt.instance;

Future<void> setupServiceLocator() async {
  // Core
  await ThemeController.loadThemeFromStorage();

  sl.registerLazySingleton<NetworkInfo>(
    () => NetworkInfo(connectivity: Connectivity()),
  );

{{#is_dio}}
  sl.registerLazySingleton<RestClient>(
    () => DioClient(networkInfo: sl<NetworkInfo>()),
  );
{{/is_dio}}
{{#is_http}}
  sl.registerLazySingleton<RestClient>(
    () => HttpClient(networkInfo: sl<NetworkInfo>()),
  );
{{/is_http}}

  // [CLEANFORGE:home:START]
  // Home Feature
  sl.registerLazySingleton<HomeRemoteDataSource>(
    () => HomeRemoteDataSourceImpl(sl<RestClient>()),
  );
  sl.registerLazySingleton<HomeLocalDataSource>(
    () => HomeLocalDataSourceImpl(),
  );
  sl.registerLazySingleton<HomeRepository>(
    () => HomeRepositoryImpl(
      remoteDataSource: sl<HomeRemoteDataSource>(),
      localDataSource: sl<HomeLocalDataSource>(),
    ),
  );
{{#has_domain_usecases}}
  sl.registerLazySingleton<GetHomeUseCase>(
    () => GetHomeUseCase(sl<HomeRepository>()),
  );
{{/has_domain_usecases}}
{{#is_cubit}}
  sl.registerFactory<HomeCubit>(
    () => HomeCubit(
{{#has_domain_usecases}}
      getHomeUseCase: sl<GetHomeUseCase>(),
{{/has_domain_usecases}}
{{^has_domain_usecases}}
      homeRepository: sl<HomeRepository>(),
{{/has_domain_usecases}}
    ),
  );
{{/is_cubit}}
{{#is_bloc}}
  sl.registerFactory<HomeBloc>(
    () => HomeBloc(
{{#has_domain_usecases}}
      getHomeUseCase: sl<GetHomeUseCase>(),
{{/has_domain_usecases}}
{{^has_domain_usecases}}
      homeRepository: sl<HomeRepository>(),
{{/has_domain_usecases}}
    ),
  );
{{/is_bloc}}
  // [CLEANFORGE:home:END]
}
