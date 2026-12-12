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
import 'package:{{package_name}}/features/home/presentation/bloc/home_event.dart';
import 'package:{{package_name}}/features/home/presentation/bloc/home_state.dart';

class HomeBloc extends Bloc<HomeEvent, HomeState> {
{{#has_domain_usecases}}
  final GetHomeUseCase _getHomeUseCase;

  HomeBloc({required GetHomeUseCase getHomeUseCase})
      : _getHomeUseCase = getHomeUseCase,
        super(const HomeInitial()) {
    on<FetchHomeDataEvent>(_onFetchHomeData);
  }
{{/has_domain_usecases}}
{{^has_domain_usecases}}
  final HomeRepository _homeRepository;

  HomeBloc({required HomeRepository homeRepository})
      : _homeRepository = homeRepository,
        super(const HomeInitial()) {
    on<FetchHomeDataEvent>(_onFetchHomeData);
  }
{{/has_domain_usecases}}

  Future<void> _onFetchHomeData(
    FetchHomeDataEvent event,
    Emitter<HomeState> emit,
  ) async {
    emit(const HomeLoading());
    try {
      final request = HomeRequestEntity(id: event.id);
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
