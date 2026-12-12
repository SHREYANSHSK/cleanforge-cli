{{#is_result_error}}
import 'package:{{package_name}}/common/core/utils/errors/result.dart';

typedef ResultFuture<T> = Future<Result<T>>;
{{/is_result_error}}
{{#is_fpdart}}
import 'package:fpdart/fpdart.dart';
import 'package:{{package_name}}/common/core/utils/errors/failures.dart';

typedef ResultFuture<T> = Future<Either<Failure, T>>;
{{/is_fpdart}}

typedef ResultVoid = ResultFuture<void>;

typedef DataMap = Map<String, dynamic>;

typedef DynamicRouteCreator<T> = String Function(T value);
