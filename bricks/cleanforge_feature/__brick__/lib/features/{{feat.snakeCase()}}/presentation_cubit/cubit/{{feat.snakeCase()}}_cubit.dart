import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:{{package_name}}/common/core/utils/logger/app_logger.dart';
import 'package:{{package_name}}/features/{{feat.snakeCase()}}/domain/entities/{{feat.snakeCase()}}_request_entity.dart';
{{#has_domain_usecases}}
import 'package:{{package_name}}/features/{{feat.snakeCase()}}/domain/usecases/{{feat.snakeCase()}}_usecase.dart';
{{/has_domain_usecases}}
{{^has_domain_usecases}}
import 'package:{{package_name}}/features/{{feat.snakeCase()}}/domain/repositories/{{feat.snakeCase()}}_repository.dart';
{{/has_domain_usecases}}
import 'package:{{package_name}}/features/{{feat.snakeCase()}}/presentation/cubit/{{feat.snakeCase()}}_state.dart';

class {{feat.pascalCase()}}Cubit extends Cubit<{{feat.pascalCase()}}State> {
{{#has_domain_usecases}}
  final Get{{feat.pascalCase()}}UseCase _get{{feat.pascalCase()}}UseCase;

  {{feat.pascalCase()}}Cubit({
    required Get{{feat.pascalCase()}}UseCase get{{feat.pascalCase()}}UseCase,
  })  : _get{{feat.pascalCase()}}UseCase = get{{feat.pascalCase()}}UseCase,
        super(const {{feat.pascalCase()}}Initial());
{{/has_domain_usecases}}
{{^has_domain_usecases}}
  final {{feat.pascalCase()}}Repository _{{feat.camelCase()}}Repository;

  {{feat.pascalCase()}}Cubit({
    required {{feat.pascalCase()}}Repository {{feat.camelCase()}}Repository,
  })  : _{{feat.camelCase()}}Repository = {{feat.camelCase()}}Repository,
        super(const {{feat.pascalCase()}}Initial());
{{/has_domain_usecases}}

  Future<void> fetch{{feat.pascalCase()}}Data() async {
    emit(const {{feat.pascalCase()}}Loading());
    try {
      final request = {{feat.pascalCase()}}RequestEntity(id: '1');
{{#has_domain_usecases}}
      final result = await _get{{feat.pascalCase()}}UseCase(
        Get{{feat.pascalCase()}}DataUseCaseParams(request: request),
      );
{{/has_domain_usecases}}
{{^has_domain_usecases}}
      final result =
          await _{{feat.camelCase()}}Repository.get{{feat.pascalCase()}}Data(request: request);
{{/has_domain_usecases}}
      if (isClosed) return;
      result.fold(
        (failure) {
          Log.error('Error while fetching {{feat.snakeCase()}} data', failure);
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
      emit({{feat.pascalCase()}}Error(e.toString()));
    }
  }
}
