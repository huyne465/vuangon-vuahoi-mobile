import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vuangon_vuahoi/api_client.dart';

/// Records the outgoing request instead of hitting the network.
class _CaptureAdapter implements HttpClientAdapter {
  RequestOptions? last;

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? body, Future<void>? cancel) async {
    last = options;
    return ResponseBody.fromString('{}', 200, headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    });
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test('sends the signed-in user token as a Bearer header', () async {
    final adapter = _CaptureAdapter();
    final dio = createApiClient(baseUrl: 'https://api.test', accessToken: () => 'jwt-123')
      ..httpClientAdapter = adapter;

    await dio.get('/me');

    expect(adapter.last!.uri.toString(), 'https://api.test/me');
    expect(adapter.last!.headers['Authorization'], 'Bearer jwt-123');
  });

  test('sends no Authorization header when signed out', () async {
    final adapter = _CaptureAdapter();
    final dio = createApiClient(baseUrl: 'https://api.test', accessToken: () => null)
      ..httpClientAdapter = adapter;

    await dio.get('/catalog/bags');

    expect(adapter.last!.headers.containsKey('Authorization'), isFalse);
  });

  test('reads the token on every request, so sign-in and sign-out apply at once', () async {
    final adapter = _CaptureAdapter();
    String? token;
    final dio = createApiClient(baseUrl: 'https://api.test', accessToken: () => token)
      ..httpClientAdapter = adapter;

    await dio.get('/a');
    expect(adapter.last!.headers.containsKey('Authorization'), isFalse);

    token = 'fresh';
    await dio.get('/b');
    expect(adapter.last!.headers['Authorization'], 'Bearer fresh');
  });
}
