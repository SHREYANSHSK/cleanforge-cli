/// Base domain-layer failure with value equality for reliable state diffing and testing.
abstract class Failure {
  const Failure(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other.runtimeType == runtimeType &&
          other is Failure &&
          other.message == message &&
          other.statusCode == statusCode);

  @override
  int get hashCode => Object.hash(runtimeType, message, statusCode);

  @override
  String toString() =>
      statusCode != null ? '$runtimeType($statusCode): $message' : message;
}

class ServerFailure extends Failure {
  const ServerFailure([
    super.message = 'Server Failure',
    int? statusCode,
  ]) : super(statusCode: statusCode);
}

class NetworkFailure extends Failure {
  const NetworkFailure([
    super.message = 'No internet connection. Please check your network.',
  ]);
}

class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure([
    super.message = 'Session expired. Please sign in again.',
  ]) : super(statusCode: 401);
}

class CacheFailure extends Failure {
  const CacheFailure([super.message = 'Cache Failure']);
}
