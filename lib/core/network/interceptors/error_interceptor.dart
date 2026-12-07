import 'package:dio/dio.dart';

import '../../error/exceptions.dart';

/// Puts a [BaseException] in every failed request's `DioException.error`, so
/// callers only ever see two cases: [NetworkException] (no answer) or
/// [ServerException] (the API said no, with its `{code, message}`).
class ErrorInterceptor extends Interceptor {
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (err.error is BaseException) return handler.next(err);
    handler.next(err.copyWith(error: _classify(err)));
  }

  static BaseException _classify(DioException err) {
    final response = err.response;
    if (response == null) {
      return NetworkException(switch (err.type) {
        DioExceptionType.connectionTimeout || DioExceptionType.sendTimeout || DioExceptionType.receiveTimeout => 'timeout',
        _ => err.message ?? err.type.name,
      });
    }
    final status = response.statusCode;
    final body = response.data;
    return ServerException(
      (body is Map ? body['message']?.toString() : null) ?? 'HTTP $status',
      code: (body is Map ? body['code']?.toString() : null) ?? 'HTTP_$status',
      statusCode: status,
    );
  }
}
