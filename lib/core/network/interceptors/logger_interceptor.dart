import 'package:dio/dio.dart';

import '../../error/exceptions.dart';
import '../../logging/app_logger.dart';

/// One line when a request leaves, one when it ends, tied together by `#id`:
///
///     I/HTTP  #7 GET /catalog/bags?category=bakery
///     I/HTTP  #7 200 183ms
///     W/HTTP  #8 404 92ms NOT_FOUND "listing not found" GET /catalog/bags/9b1f
///
/// Headers are never printed, so tokens stay out of the console. Added after
/// [ErrorInterceptor] so failures arrive already classified.
class LoggerInterceptor extends Interceptor {
  int _next = 0;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final id = ++_next;
    options.extra['log.id'] = id;
    options.extra['log.watch'] = Stopwatch()..start();
    AppLogger.i('HTTP', '#$id ${options.method} ${_path(options)}');
    handler.next(options);
  }

  @override
  void onResponse(Response<dynamic> response, ResponseInterceptorHandler handler) {
    final options = response.requestOptions;
    AppLogger.i('HTTP', '#${options.extra['log.id']} ${response.statusCode} ${_elapsed(options)}');
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final options = err.requestOptions;
    final error = err.error;
    final (status, reason) = switch (error) {
      ServerException e => ('${e.statusCode}', '${e.code} "${e.message}"'),
      NetworkException e => ('network', e.message),
      _ => (err.type.name, '${error ?? err.message}'),
    };
    final line = '#${options.extra['log.id']} $status ${_elapsed(options)} $reason ${options.method} ${_path(options)}';
    final serverDown = (err.response?.statusCode ?? 0) >= 500;
    serverDown ? AppLogger.e('HTTP', line) : AppLogger.w('HTTP', line);
    handler.next(err);
  }

  static String _path(RequestOptions o) =>
      o.uri.hasQuery ? '${o.uri.path}?${Uri.decodeQueryComponent(o.uri.query)}' : o.uri.path;

  static String _elapsed(RequestOptions o) => '${(o.extra['log.watch'] as Stopwatch?)?.elapsedMilliseconds ?? '?'}ms';
}
