import 'package:get/get.dart';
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
import 'package:{{package_name}}/features/{{feat.snakeCase()}}/presentation/states/{{feat.snakeCase()}}_state.dart';

class {{feat.pascalCase()}}Controller extends GetxController {
  final {{feat.pascalCase()}}State state;
{{#has_domain_usecases}}
  final Get{{feat.pascalCase()}}UseCase get{{feat.pascalCase()}}UseCase;

  {{feat.pascalCase()}}Controller({
    required this.get{{feat.pascalCase()}}UseCase,
    required this.state,
  });
{{/has_domain_usecases}}
{{^has_domain_usecases}}
  final {{feat.pascalCase()}}Repository {{feat.camelCase()}}Repository;

  {{feat.pascalCase()}}Controller({
    required this.{{feat.camelCase()}}Repository,
    required this.state,
  });
{{/has_domain_usecases}}

  @override
  void onInit() {
    super.onInit();
    fetch{{feat.pascalCase()}}Data();
  }

  Future<void> fetch{{feat.pascalCase()}}Data() async {
    state.isLoading.value = true;

    try {
      final request = {{feat.pascalCase()}}RequestEntity(id: '1');
{{#has_domain_usecases}}
      final result = await get{{feat.pascalCase()}}UseCase(
        Get{{feat.pascalCase()}}DataUseCaseParams(request: request),
      );
{{/has_domain_usecases}}
{{^has_domain_usecases}}
      final result = await {{feat.camelCase()}}Repository.get{{feat.pascalCase()}}Data(
        request: request,
      );
{{/has_domain_usecases}}
      result.fold(
        (failure) {
          Log.error(failure, ['Error while fetching {{feat.pascalCase()}} Data']);
          showToastNotification(
            title: 'Could not fetch details',
            body: 'Please try again later',
            messageType: ToastificationType.error,
          );
          state.isLoading.value = false;
        },
        (data) {
          state.{{feat.camelCase()}}Data.value = data;
          state.isLoading.value = false;
        },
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
      state.isLoading.value = false;
    }
  }
}
