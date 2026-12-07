import 'package:dio/dio.dart';

import '../error/exceptions.dart';

/// Base for datasources that call the API through the shared [Dio].
abstract class BaseRemoteDataSource {
  BaseRemoteDataSource(this.dio);
  final Dio dio;

  /// Runs [request] and parses its body with [parse]. A failed request throws
  /// the [BaseException] that ErrorInterceptor attached (server vs network).
  Future<T> safeCall<T>(Future<Response<dynamic>> Function() request, T Function(dynamic data) parse) async {
    final Response<dynamic> response;
    try {
      response = await request();
    } on DioException catch (e) {
      final error = e.error;
      if (error is BaseException) throw error;
      rethrow;
    }
    return parse(response.data);
  }
}
