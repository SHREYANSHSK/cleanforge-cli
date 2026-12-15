{{#is_riverpod}}
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
{{#is_fpdart}}
import 'package:fpdart/fpdart.dart';
{{/is_fpdart}}
import 'package:mocktail/mocktail.dart';
import 'package:{{package_name}}/common/core/utils/errors/failures.dart';
{{#is_result_error}}
import 'package:{{package_name}}/common/core/utils/errors/result.dart';
{{/is_result_error}}
import 'package:{{package_name}}/features/{{feat.snakeCase()}}/domain/entities/{{feat.snakeCase()}}_entity.dart';
import 'package:{{package_name}}/features/{{feat.snakeCase()}}/domain/entities/{{feat.snakeCase()}}_request_entity.dart';
{{#has_domain_usecases}}
import 'package:{{package_name}}/features/{{feat.snakeCase()}}/domain/usecases/{{feat.snakeCase()}}_usecase.dart';
{{/has_domain_usecases}}
{{^has_domain_usecases}}
import 'package:{{package_name}}/features/{{feat.snakeCase()}}/domain/repositories/{{feat.snakeCase()}}_repository.dart';
{{/has_domain_usecases}}
import 'package:{{package_name}}/features/{{feat.snakeCase()}}/presentation/providers/{{feat.snakeCase()}}_provider.dart';

{{#has_domain_usecases}}
class MockGet{{feat.pascalCase()}}UseCase extends Mock
    implements Get{{feat.pascalCase()}}UseCase {}
{{/has_domain_usecases}}
{{^has_domain_usecases}}
class Mock{{feat.pascalCase()}}Repository extends Mock
    implements {{feat.pascalCase()}}Repository {}
{{/has_domain_usecases}}

void main() {
{{#has_domain_usecases}}
  late MockGet{{feat.pascalCase()}}UseCase mockUseCase;
{{/has_domain_usecases}}
{{^has_domain_usecases}}
  late Mock{{feat.pascalCase()}}Repository mockRepository;
{{/has_domain_usecases}}

  setUpAll(() {
{{#has_domain_usecases}}
    registerFallbackValue(
      Get{{feat.pascalCase()}}DataUseCaseParams(
        request: {{feat.pascalCase()}}RequestEntity(id: '1'),
      ),
    );
{{/has_domain_usecases}}
{{^has_domain_usecases}}
    registerFallbackValue({{feat.pascalCase()}}RequestEntity(id: '1'));
{{/has_domain_usecases}}
  });

  setUp(() {
{{#has_domain_usecases}}
    mockUseCase = MockGet{{feat.pascalCase()}}UseCase();
{{/has_domain_usecases}}
{{^has_domain_usecases}}
    mockRepository = Mock{{feat.pascalCase()}}Repository();
{{/has_domain_usecases}}
  });

  group('{{feat.pascalCase()}}Notifier', () {
    test('updates state to AsyncData when fetch succeeds', () async {
      final entity = {{feat.pascalCase()}}Entity(id: '1', name: 'Test');
{{#has_domain_usecases}}
      when(() => mockUseCase(any())).thenAnswer(
        (_) async => {{#is_result_error}}Success(entity){{/is_result_error}}{{#is_fpdart}}Right(entity){{/is_fpdart}},
      );
      final container = ProviderContainer(
        overrides: [
          get{{feat.pascalCase()}}UseCaseProvider.overrideWithValue(mockUseCase),
        ],
      );
{{/has_domain_usecases}}
{{^has_domain_usecases}}
      when(
        () => mockRepository.get{{feat.pascalCase()}}Data(
          request: any(named: 'request'),
        ),
      ).thenAnswer(
        (_) async => {{#is_result_error}}Success(entity){{/is_result_error}}{{#is_fpdart}}Right(entity){{/is_fpdart}},
      );
      final container = ProviderContainer(
        overrides: [
          {{feat.camelCase()}}RepositoryProvider.overrideWithValue(mockRepository),
        ],
      );
{{/has_domain_usecases}}
      addTearDown(container.dispose);

      await container
          .read({{feat.camelCase()}}NotifierProvider.notifier)
          .fetch{{feat.pascalCase()}}Data();

      final state = container.read({{feat.camelCase()}}NotifierProvider);
      expect(state.value, equals(entity));
    });

    test('updates state to AsyncError when fetch fails', () async {
{{#has_domain_usecases}}
      when(() => mockUseCase(any())).thenAnswer(
        (_) async => {{#is_result_error}}const Err(ServerFailure('error')){{/is_result_error}}{{#is_fpdart}}const Left(ServerFailure('error')){{/is_fpdart}},
      );
      final container = ProviderContainer(
        overrides: [
          get{{feat.pascalCase()}}UseCaseProvider.overrideWithValue(mockUseCase),
        ],
      );
{{/has_domain_usecases}}
{{^has_domain_usecases}}
      when(
        () => mockRepository.get{{feat.pascalCase()}}Data(
          request: any(named: 'request'),
        ),
      ).thenAnswer(
        (_) async => {{#is_result_error}}const Err(ServerFailure('error')){{/is_result_error}}{{#is_fpdart}}const Left(ServerFailure('error')){{/is_fpdart}},
      );
      final container = ProviderContainer(
        overrides: [
          {{feat.camelCase()}}RepositoryProvider.overrideWithValue(mockRepository),
        ],
      );
{{/has_domain_usecases}}
      addTearDown(container.dispose);

      await container
          .read({{feat.camelCase()}}NotifierProvider.notifier)
          .fetch{{feat.pascalCase()}}Data();

      final state = container.read({{feat.camelCase()}}NotifierProvider);
      expect(state.hasError, isTrue);
    });
  });
}
{{/is_riverpod}}
