{{#is_getx}}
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
import 'package:{{package_name}}/features/{{feat.snakeCase()}}/presentation/controllers/{{feat.snakeCase()}}_controller.dart';
import 'package:{{package_name}}/features/{{feat.snakeCase()}}/presentation/states/{{feat.snakeCase()}}_state.dart';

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
  late {{feat.pascalCase()}}State state;
  late {{feat.pascalCase()}}Controller controller;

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
    state = {{feat.pascalCase()}}State();
{{#has_domain_usecases}}
    mockUseCase = MockGet{{feat.pascalCase()}}UseCase();
    controller = {{feat.pascalCase()}}Controller(
      get{{feat.pascalCase()}}UseCase: mockUseCase,
      state: state,
    );
{{/has_domain_usecases}}
{{^has_domain_usecases}}
    mockRepository = Mock{{feat.pascalCase()}}Repository();
    controller = {{feat.pascalCase()}}Controller(
      {{feat.camelCase()}}Repository: mockRepository,
      state: state,
    );
{{/has_domain_usecases}}
  });

  group('fetch{{feat.pascalCase()}}Data', () {
    test('updates state data and stops loading on success', () async {
      final entity = {{feat.pascalCase()}}Entity(id: '1', name: 'Test');
{{#has_domain_usecases}}
      when(() => mockUseCase(any())).thenAnswer(
        (_) async => {{#is_result_error}}Success(entity){{/is_result_error}}{{#is_fpdart}}Right(entity){{/is_fpdart}},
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
{{/has_domain_usecases}}

      await controller.fetch{{feat.pascalCase()}}Data();

      expect(state.isLoading.value, isFalse);
      expect(state.{{feat.camelCase()}}Data.value, equals(entity));
    });

    test('stops loading on failure', () async {
{{#has_domain_usecases}}
      when(() => mockUseCase(any())).thenAnswer(
        (_) async => {{#is_result_error}}const Err(ServerFailure('error')){{/is_result_error}}{{#is_fpdart}}const Left(ServerFailure('error')){{/is_fpdart}},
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
{{/has_domain_usecases}}

      await controller.fetch{{feat.pascalCase()}}Data();

      expect(state.isLoading.value, isFalse);
    });
  });
}
{{/is_getx}}
