import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vuangon_vuahoi/core/error/exceptions.dart';
import 'package:vuangon_vuahoi/core/network/dio_client.dart';

import '../../helpers/fake_http_adapter.dart';

Dio _dio(FakeHttpAdapter adapter, {String? Function()? token}) =>
    buildDio(baseUrl: 'https://api.test', accessToken: token ?? () => null)..httpClientAdapter = adapter;

/// Runs [request] and returns what the caller sees in `DioException.error`.
Future<Object?> _errorOf(Future<void> request) async {
  try {
    await request;
  } on DioException catch (e) {
    return e.error;
  }
  fail('request should have failed');
}

void main() {
  group('auth', () {
    test('sends the signed-in user token as a Bearer header', () async {
      final adapter = FakeHttpAdapter();
      await _dio(adapter, token: () => 'jwt-123').get('/me');

      expect(adapter.last.uri.toString(), 'https://api.test/me');
      expect(adapter.last.headers['Authorization'], 'Bearer jwt-123');
    });

    test('sends no Authorization header when signed out', () async {
      final adapter = FakeHttpAdapter();
      await _dio(adapter).get('/catalog/bags');

      expect(adapter.last.headers.containsKey('Authorization'), isFalse);
    });

    test('reads the token on every request, so sign-in and sign-out apply at once', () async {
      final adapter = FakeHttpAdapter();
      String? token;
      final dio = _dio(adapter, token: () => token);

      await dio.get('/a');
      expect(adapter.last.headers.containsKey('Authorization'), isFalse);

      token = 'fresh';
      await dio.get('/b');
      expect(adapter.last.headers['Authorization'], 'Bearer fresh');
    });
  });

  group('errors', () {
    test("keeps the API's {code, message} and status", () async {
      final adapter = FakeHttpAdapter((_) => const FakeReply(404, {'code': 'NOT_FOUND', 'message': 'listing not found'}));

      final error = await _errorOf(_dio(adapter).get('/catalog/bags/x'));

      expect(
        error,
        isA<ServerException>()
            .having((e) => e.code, 'code', 'NOT_FOUND')
            .having((e) => e.statusCode, 'statusCode', 404)
            .having((e) => e.message, 'message', 'listing not found'),
      );
    });

    test('names the status when the body is not our JSON (proxy or gateway page)', () async {
      final adapter = FakeHttpAdapter((_) => const FakeReply(502, '<html>Bad Gateway</html>'));

      final error = await _errorOf(_dio(adapter).get('/catalog/bags'));

      expect(error, isA<ServerException>().having((e) => e.code, 'code', 'HTTP_502').having((e) => e.statusCode, 'statusCode', 502));
    });

    test('no connection is a network error, not a server error', () async {
      final adapter = FakeHttpAdapter()..offline = true;

      expect(await _errorOf(_dio(adapter).get('/catalog/bags')), isA<NetworkException>());
    });

    test('a timeout is a network error', () async {
      final adapter = FakeHttpAdapter((o) => throw DioException.receiveTimeout(
            timeout: const Duration(seconds: 15),
            requestOptions: o,
          ));

      expect(await _errorOf(_dio(adapter).get('/catalog/bags')), isA<NetworkException>());
    });
  });
}
