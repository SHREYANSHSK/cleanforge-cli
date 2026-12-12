import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:toastification/toastification.dart';
import 'package:{{package_name}}/common/core/utils/logger/app_logger.dart';
import 'package:{{package_name}}/common/widgets/toast_message.dart';
import 'package:{{package_name}}/features/home/domain/entities/home_request_entity.dart';
{{#has_domain_usecases}}
import 'package:{{package_name}}/features/home/domain/usecases/home_usecase.dart';
{{/has_domain_usecases}}
{{^has_domain_usecases}}
import 'package:{{package_name}}/features/home/domain/repositories/home_repository.dart';
{{/has_domain_usecases}}
import 'package:{{package_name}}/features/home/presentation/cubit/home_state.dart';

class HomeCubit extends Cubit<HomeState> {
{{#has_domain_usecases}}
  final GetHomeUseCase _getHomeUseCase;

  HomeCubit({required GetHomeUseCase getHomeUseCase})
      : _getHomeUseCase = getHomeUseCase,
        super(const HomeInitial());
{{/has_domain_usecases}}
{{^has_domain_usecases}}
  final HomeRepository _homeRepository;

  HomeCubit({required HomeRepository homeRepository})
      : _homeRepository = homeRepository,
        super(const HomeInitial());
{{/has_domain_usecases}}

  Future<void> fetchHomeData() async {
    emit(const HomeLoading());
    try {
      final request = HomeRequestEntity(id: '1');
{{#has_domain_usecases}}
      final result =
          await _getHomeUseCase(GetHomeDataUseCaseParams(request: request));
{{/has_domain_usecases}}
{{^has_domain_usecases}}
      final result = await _homeRepository.getHomeData(request: request);
{{/has_domain_usecases}}
      result.fold(
        (failure) {
          Log.error(failure, ['Error while fetching Home Data']);
          showToastNotification(
            title: 'Could not fetch details',
            body: 'Please try again later',
            messageType: ToastificationType.error,
          );
          emit(HomeError(failure.message));
        },
        (data) => emit(HomeLoaded(data)),
      );
    } catch (e, stackTrace) {
      Log.error('Unexpected error fetching home data', e, stackTrace);
      showToastNotification(
        title: 'Failed Fetching HomeData',
        body: 'An unexpected error occurred. Please try again.',
        messageType: ToastificationType.error,
      );
      emit(HomeError(e.toString()));
    }
  }
}
