import 'package:get/get.dart';
import 'package:{{package_name}}/common/core/utils/logger/app_logger.dart';
import 'package:{{package_name}}/features/home/domain/entities/home_request_entity.dart';
{{#has_domain_usecases}}
import 'package:{{package_name}}/features/home/domain/usecases/home_usecase.dart';
{{/has_domain_usecases}}
{{^has_domain_usecases}}
import 'package:{{package_name}}/features/home/domain/repositories/home_repository.dart';
{{/has_domain_usecases}}
import 'package:{{package_name}}/features/home/presentation/states/home_state.dart';

class HomeController extends GetxController {
  final HomeState state;
{{#has_domain_usecases}}
  final GetHomeUseCase getHomeUseCase;

  HomeController({required this.getHomeUseCase, required this.state});
{{/has_domain_usecases}}
{{^has_domain_usecases}}
  final HomeRepository homeRepository;

  HomeController({required this.homeRepository, required this.state});
{{/has_domain_usecases}}

  @override
  void onInit() {
    super.onInit();
    fetchHomeData();
  }

  Future<void> fetchHomeData() async {
    state.isLoading.value = true;

    try {
      final request = HomeRequestEntity(id: '1');
{{#has_domain_usecases}}
      final result =
          await getHomeUseCase(GetHomeDataUseCaseParams(request: request));
{{/has_domain_usecases}}
{{^has_domain_usecases}}
      final result = await homeRepository.getHomeData(request: request);
{{/has_domain_usecases}}
      result.fold(
        (failure) {
          Log.error('Error while fetching home data', failure);
          state.isLoading.value = false;
        },
        (data) {
          state.homeData.value = data;
          state.isLoading.value = false;
        },
      );
    } catch (e, stackTrace) {
      Log.error('Unexpected error fetching home data', e, stackTrace);
      state.isLoading.value = false;
    }
  }
}
