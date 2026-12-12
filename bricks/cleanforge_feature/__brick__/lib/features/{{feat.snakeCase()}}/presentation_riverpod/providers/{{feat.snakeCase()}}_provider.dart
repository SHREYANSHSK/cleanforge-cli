import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:{{package_name}}/app/di/core_providers.dart';
import 'package:{{package_name}}/features/{{feat.snakeCase()}}/data/datasources/local/{{feat.snakeCase()}}_local_datasource.dart';
import 'package:{{package_name}}/features/{{feat.snakeCase()}}/data/datasources/remote/{{feat.snakeCase()}}_remote_datasource.dart';
import 'package:{{package_name}}/features/{{feat.snakeCase()}}/data/repositories/{{feat.snakeCase()}}_repository_impl.dart';
import 'package:{{package_name}}/features/{{feat.snakeCase()}}/domain/entities/{{feat.snakeCase()}}_entity.dart';
import 'package:{{package_name}}/features/{{feat.snakeCase()}}/domain/entities/{{feat.snakeCase()}}_request_entity.dart';
import 'package:{{package_name}}/features/{{feat.snakeCase()}}/domain/repositories/{{feat.snakeCase()}}_repository.dart';
{{#has_domain_usecases}}
import 'package:{{package_name}}/features/{{feat.snakeCase()}}/domain/usecases/{{feat.snakeCase()}}_usecase.dart';
{{/has_domain_usecases}}

part '{{feat.snakeCase()}}_provider.g.dart';

@riverpod
{{feat.pascalCase()}}RemoteDataSource {{feat.camelCase()}}RemoteDataSource(Ref ref) {
  return {{feat.pascalCase()}}RemoteDataSourceImpl(ref.watch(restClientProvider));
}

@riverpod
{{feat.pascalCase()}}LocalDataSource {{feat.camelCase()}}LocalDataSource(Ref ref) {
  return {{feat.pascalCase()}}LocalDataSourceImpl();
}

@riverpod
{{feat.pascalCase()}}Repository {{feat.camelCase()}}Repository(Ref ref) {
  return {{feat.pascalCase()}}RepositoryImpl(
    remoteDataSource: ref.watch({{feat.camelCase()}}RemoteDataSourceProvider),
    localDataSource: ref.watch({{feat.camelCase()}}LocalDataSourceProvider),
  );
}

{{#has_domain_usecases}}
@riverpod
Get{{feat.pascalCase()}}UseCase get{{feat.pascalCase()}}UseCase(Ref ref) {
  return Get{{feat.pascalCase()}}UseCase(
    ref.watch({{feat.camelCase()}}RepositoryProvider),
  );
}
{{/has_domain_usecases}}

@riverpod
class {{feat.pascalCase()}}Notifier extends _${{feat.pascalCase()}}Notifier {
  @override
  FutureOr<{{feat.pascalCase()}}Entity?> build() async {
    return null;
  }

  Future<void> fetch{{feat.pascalCase()}}Data() async {
    state = const AsyncLoading();
    final request = {{feat.pascalCase()}}RequestEntity(id: '1');
{{#has_domain_usecases}}
    final result = await ref.read(get{{feat.pascalCase()}}UseCaseProvider).call(
          Get{{feat.pascalCase()}}DataUseCaseParams(request: request),
        );
{{/has_domain_usecases}}
{{^has_domain_usecases}}
    final result = await ref
        .read({{feat.camelCase()}}RepositoryProvider)
        .get{{feat.pascalCase()}}Data(request: request);
{{/has_domain_usecases}}
    state = result.fold(
      (failure) => AsyncError(failure, StackTrace.current),
      (data) => AsyncData(data),
    );
  }
}
