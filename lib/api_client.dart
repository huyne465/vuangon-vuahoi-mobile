import 'package:dio/dio.dart';

/// HTTP client for the NestJS API. [accessToken] is read on every request,
/// so a sign-in or sign-out takes effect without rebuilding the client.
Dio createApiClient({required String baseUrl, required String? Function() accessToken}) {
  final dio = Dio(BaseOptions(
    baseUrl: baseUrl,
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 15),
  ));
  dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
    final token = accessToken();
    if (token != null) options.headers['Authorization'] = 'Bearer $token';
    handler.next(options);
  }));
  return dio;
}
