/// Data-layer errors. The network layer puts one in `DioException.error`;
/// datasources rethrow it and repositories turn it into a `Failure`.
sealed class BaseException implements Exception {
  const BaseException(this.message);
  final String message;
}

/// The API answered with an error. [code] is the backend's `{code}`
/// (NOT_FOUND, RATE_LIMITED, …) or `HTTP_<status>` when the body was not ours.
class ServerException extends BaseException {
  const ServerException(super.message, {required this.code, this.statusCode});
  final String code;
  final int? statusCode;

  @override
  String toString() => 'ServerException($statusCode $code: $message)';
}

/// No answer at all: offline, DNS, timeout, TLS. Kept apart from [ServerException]
/// so the UI can say "check your connection" instead of "something broke".
class NetworkException extends BaseException {
  const NetworkException(super.message);

  @override
  String toString() => 'NetworkException($message)';
}
