import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:toastification/toastification.dart';
import 'package:{{package_name}}/common/core/utils/logger/app_logger.dart';
import 'package:{{package_name}}/common/widgets/toast_message.dart';
import 'package:{{package_name}}/features/{{feat.snakeCase()}}/domain/entities/{{feat.snakeCase()}}_request_entity.dart';
{{#has_domain_usecases}}
import 'package:{{package_name}}/features/{{feat.snakeCase()}}/domain/usecases/{{feat.snakeCase()}}_usecase.dart';
{{/has_domain_usecases}}
{{^has_domain_usecases}}
import 'package:{{package_name}}/features/{{feat.snakeCase()}}/domain/repositories/{{feat.snakeCase()}}_repository.dart';
{{/has_domain_usecases}}
import 'package:{{package_name}}/features/{{feat.snakeCase()}}/presentation/bloc/{{feat.snakeCase()}}_event.dart';
import 'package:{{package_name}}/features/{{feat.snakeCase()}}/presentation/bloc/{{feat.snakeCase()}}_state.dart';

class {{feat.pascalCase()}}Bloc
    extends Bloc<{{feat.pascalCase()}}Event, {{feat.pascalCase()}}State> {
{{#has_domain_usecases}}
  final Get{{feat.pascalCase()}}UseCase _get{{feat.pascalCase()}}UseCase;

  {{feat.pascalCase()}}Bloc({
    required Get{{feat.pascalCase()}}UseCase get{{feat.pascalCase()}}UseCase,
  })  : _get{{feat.pascalCase()}}UseCase = get{{feat.pascalCase()}}UseCase,
        super(const {{feat.pascalCase()}}Initial()) {
    on<Fetch{{feat.pascalCase()}}DataEvent>(_onFetchData);
  }
{{/has_domain_usecases}}
{{^has_domain_usecases}}
  final {{feat.pascalCase()}}Repository _{{feat.camelCase()}}Repository;

  {{feat.pascalCase()}}Bloc({
    required {{feat.pascalCase()}}Repository {{feat.camelCase()}}Repository,
  })  : _{{feat.camelCase()}}Repository = {{feat.camelCase()}}Repository,
        super(const {{feat.pascalCase()}}Initial()) {
    on<Fetch{{feat.pascalCase()}}DataEvent>(_onFetchData);
  }
{{/has_domain_usecases}}

  Future<void> _onFetchData(
    Fetch{{feat.pascalCase()}}DataEvent event,
    Emitter<{{feat.pascalCase()}}State> emit,
  ) async {
    emit(const {{feat.pascalCase()}}Loading());
    try {
      final request = {{feat.pascalCase()}}RequestEntity(id: event.id);
{{#has_domain_usecases}}
      final result = await _get{{feat.pascalCase()}}UseCase(
        Get{{feat.pascalCase()}}DataUseCaseParams(request: request),
      );
{{/has_domain_usecases}}
{{^has_domain_usecases}}
      final result =
          await _{{feat.camelCase()}}Repository.get{{feat.pascalCase()}}Data(request: request);
{{/has_domain_usecases}}
      result.fold(
        (failure) {
          Log.error(failure, ['Error while fetching {{feat.pascalCase()}} Data']);
          showToastNotification(
            title: 'Could not fetch details',
            body: 'Please try again later',
            messageType: ToastificationType.error,
          );
          emit({{feat.pascalCase()}}Error(failure.message));
        },
        (data) => emit({{feat.pascalCase()}}Loaded(data)),
      );
    } catch (e, stackTrace) {
      Log.error(
        'Unexpected error fetching {{feat.snakeCase()}} data',
        e,
        stackTrace,
      );
      showToastNotification(
        title: 'Failed Fetching {{feat.pascalCase()}}',
        body: 'An unexpected error occurred. Please try again.',
        messageType: ToastificationType.error,
      );
      emit({{feat.pascalCase()}}Error(e.toString()));
    }
  }
}
