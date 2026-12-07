import 'package:dio/dio.dart';

/// Adds `Authorization: Bearer <token>`. [accessToken] is read on every request,
/// so a sign-in or sign-out takes effect without rebuilding the client.
class AuthInterceptor extends Interceptor {
  AuthInterceptor(this.accessToken);
  final String? Function() accessToken;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final token = accessToken();
    if (token != null) options.headers['Authorization'] = 'Bearer $token';
    handler.next(options);
  }
}
