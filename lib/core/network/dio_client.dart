import 'package:dio/dio.dart';

import 'interceptors/auth_interceptor.dart';
import 'interceptors/error_interceptor.dart';
import 'interceptors/logger_interceptor.dart';

/// HTTP client for the NestJS API.
///
/// Interceptor order matters (Dio runs them in order for requests, responses
/// and errors): Auth adds the token, Error classifies failures, Logger goes
/// last so it prints the final request and the classified error.
Dio buildDio({required String baseUrl, required String? Function() accessToken}) => Dio(BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
    ))
      ..interceptors.addAll([AuthInterceptor(accessToken), ErrorInterceptor(), LoggerInterceptor()]);
