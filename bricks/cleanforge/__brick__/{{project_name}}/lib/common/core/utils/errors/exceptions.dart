/// Typed data-layer exception thrown when a remote API call fails.
class APIException implements Exception {
  final String message;
  final int statusCode;

  const APIException({
    required this.message,
    required this.statusCode,
  });

  /// Returns `true` when the server rejected the request due to auth expiry.
  bool get isUnauthorized =>
      statusCode == 401 || message.toLowerCase().contains('invalid token');

  @override
  String toString() => '$message (code: $statusCode)';
}

/// Typed data-layer exception thrown when no network connection is available.
class NoInternetException implements Exception {
  final String message;

  const NoInternetException({
    this.message = 'No internet connection. Please check your network.',
  });

  @override
  String toString() => 'NoInternetException: $message';
}

/// Typed data-layer exception thrown when local or secure storage fails.
class StorageException implements Exception {
  final String message;

  const StorageException({required this.message});

  @override
  String toString() => 'StorageException: $message';
}
