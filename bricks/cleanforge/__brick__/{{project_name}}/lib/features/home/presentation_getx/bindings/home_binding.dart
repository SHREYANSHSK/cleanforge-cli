import 'package:get/get.dart';
import 'package:{{package_name}}/features/home/data/datasources/local/home_local_datasource.dart';
import 'package:{{package_name}}/features/home/data/datasources/remote/home_remote_datasource.dart';
import 'package:{{package_name}}/features/home/data/repositories/home_repository_impl.dart';
import 'package:{{package_name}}/features/home/domain/repositories/home_repository.dart';
{{#has_domain_usecases}}
import 'package:{{package_name}}/features/home/domain/usecases/home_usecase.dart';
{{/has_domain_usecases}}
import 'package:{{package_name}}/features/home/presentation/controllers/home_controller.dart';
import 'package:{{package_name}}/features/home/presentation/states/home_state.dart';

class HomeBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<HomeRemoteDataSource>(
      () => HomeRemoteDataSourceImpl(Get.find()),
    );
    Get.lazyPut<HomeLocalDataSource>(
      () => HomeLocalDataSourceImpl(),
    );
    Get.lazyPut<HomeRepository>(
      () => HomeRepositoryImpl(
        remoteDataSource: Get.find(),
        localDataSource: Get.find(),
      ),
    );
{{#has_domain_usecases}}
    Get.lazyPut<GetHomeUseCase>(
      () => GetHomeUseCase(Get.find()),
    );
{{/has_domain_usecases}}
    Get.lazyPut<HomeState>(() => HomeState());
    Get.lazyPut(
      () => HomeController(
{{#has_domain_usecases}}
        getHomeUseCase: Get.find<GetHomeUseCase>(),
{{/has_domain_usecases}}
{{^has_domain_usecases}}
        homeRepository: Get.find<HomeRepository>(),
{{/has_domain_usecases}}
        state: Get.find<HomeState>(),
      ),
    );
  }
}
