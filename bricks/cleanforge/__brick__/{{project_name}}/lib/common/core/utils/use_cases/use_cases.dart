import 'package:{{package_name}}/common/core/utils/type_def/type_def.dart';

/// Base contract for use cases that accept an input parameter [Params].
abstract class UseCaseWithParams<T, Params> {
  const UseCaseWithParams();

  ResultFuture<T> call(Params params);
}

/// Base contract for use cases that take no input parameters.
abstract class UseCaseWithoutParams<T> {
  const UseCaseWithoutParams();

  ResultFuture<T> call();
}
