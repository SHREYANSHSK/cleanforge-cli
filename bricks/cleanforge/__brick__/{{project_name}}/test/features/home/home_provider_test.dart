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
import 'package:{{package_name}}/features/home/domain/entities/home_entity.dart';
import 'package:{{package_name}}/features/home/domain/entities/home_request_entity.dart';
{{#has_domain_usecases}}
import 'package:{{package_name}}/features/home/domain/usecases/home_usecase.dart';
{{/has_domain_usecases}}
{{^has_domain_usecases}}
import 'package:{{package_name}}/features/home/domain/repositories/home_repository.dart';
{{/has_domain_usecases}}
import 'package:{{package_name}}/features/home/presentation/providers/home_provider.dart';

{{#has_domain_usecases}}
class MockGetHomeUseCase extends Mock implements GetHomeUseCase {}
{{/has_domain_usecases}}
{{^has_domain_usecases}}
class MockHomeRepository extends Mock implements HomeRepository {}
{{/has_domain_usecases}}

void main() {
{{#has_domain_usecases}}
  late MockGetHomeUseCase mockUseCase;
{{/has_domain_usecases}}
{{^has_domain_usecases}}
  late MockHomeRepository mockRepository;
{{/has_domain_usecases}}

  setUpAll(() {
{{#has_domain_usecases}}
    registerFallbackValue(
      GetHomeDataUseCaseParams(request: HomeRequestEntity(id: '1')),
    );
{{/has_domain_usecases}}
{{^has_domain_usecases}}
    registerFallbackValue(HomeRequestEntity(id: '1'));
{{/has_domain_usecases}}
  });

  setUp(() {
{{#has_domain_usecases}}
    mockUseCase = MockGetHomeUseCase();
{{/has_domain_usecases}}
{{^has_domain_usecases}}
    mockRepository = MockHomeRepository();
{{/has_domain_usecases}}
  });

  group('HomeNotifier', () {
    test('updates state to AsyncData when fetch succeeds', () async {
      final entity = HomeEntity(id: '1', name: 'Test');
{{#has_domain_usecases}}
      when(() => mockUseCase(any())).thenAnswer(
        (_) async => {{#is_result_error}}Success(entity){{/is_result_error}}{{#is_fpdart}}Right(entity){{/is_fpdart}},
      );
      final container = ProviderContainer(
        overrides: [
          getHomeUseCaseProvider.overrideWithValue(mockUseCase),
        ],
      );
{{/has_domain_usecases}}
{{^has_domain_usecases}}
      when(
        () => mockRepository.getHomeData(request: any(named: 'request')),
      ).thenAnswer(
        (_) async => {{#is_result_error}}Success(entity){{/is_result_error}}{{#is_fpdart}}Right(entity){{/is_fpdart}},
      );
      final container = ProviderContainer(
        overrides: [
          homeRepositoryProvider.overrideWithValue(mockRepository),
        ],
      );
{{/has_domain_usecases}}
      addTearDown(container.dispose);

      await container.read(homeNotifierProvider.notifier).fetchHomeData();

      final state = container.read(homeNotifierProvider);
      expect(state.value, equals(entity));
    });

    test('updates state to AsyncError when fetch fails', () async {
{{#has_domain_usecases}}
      when(() => mockUseCase(any())).thenAnswer(
        (_) async => {{#is_result_error}}const Err(ServerFailure('error')){{/is_result_error}}{{#is_fpdart}}const Left(ServerFailure('error')){{/is_fpdart}},
      );
      final container = ProviderContainer(
        overrides: [
          getHomeUseCaseProvider.overrideWithValue(mockUseCase),
        ],
      );
{{/has_domain_usecases}}
{{^has_domain_usecases}}
      when(
        () => mockRepository.getHomeData(request: any(named: 'request')),
      ).thenAnswer(
        (_) async => {{#is_result_error}}const Err(ServerFailure('error')){{/is_result_error}}{{#is_fpdart}}const Left(ServerFailure('error')){{/is_fpdart}},
      );
      final container = ProviderContainer(
        overrides: [
          homeRepositoryProvider.overrideWithValue(mockRepository),
        ],
      );
{{/has_domain_usecases}}
      addTearDown(container.dispose);

      await container.read(homeNotifierProvider.notifier).fetchHomeData();

      final state = container.read(homeNotifierProvider);
      expect(state.hasError, isTrue);
    });
  });
}
{{/is_riverpod}}
