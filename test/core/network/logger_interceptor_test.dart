import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vuangon_vuahoi/core/network/dio_client.dart';

import '../../helpers/fake_http_adapter.dart';

/// Collects what the app prints for the rest of the test.
List<String> captureLogs() {
  final lines = <String>[];
  debugPrint = (String? message, {int? wrapWidth}) => lines.add(message ?? '');
  addTearDown(() => debugPrint = debugPrintThrottled);
  return lines;
}

void main() {
  test('logs one line per request and one per response, tied by #id, with status and time', () async {
    final logs = captureLogs();
    final dio = buildDio(baseUrl: 'https://api.test', accessToken: () => 'jwt-secret')
      ..httpClientAdapter = FakeHttpAdapter((_) => {'items': []});

    await dio.get('/catalog/bags', queryParameters: {'category': 'bakery', 'q': 'banh mi'});

    expect(logs, hasLength(2));
    expect(logs[0], matches(RegExp(r'I/HTTP +#(\d+) GET /catalog/bags\?category=bakery&q=banh mi$')));
    final id = RegExp(r'#\d+').firstMatch(logs[0])![0];
    expect(logs[1], matches(RegExp('I/HTTP +$id 200 \\d+ms')));
  });

  test('never prints the access token or other headers', () async {
    final logs = captureLogs();
    final dio = buildDio(baseUrl: 'https://api.test', accessToken: () => 'jwt-secret')
      ..httpClientAdapter = FakeHttpAdapter((_) => const FakeReply(401, {'code': 'UNAUTHENTICATED', 'message': 'token expired'}));

    await expectLater(dio.get('/me'), throwsA(isA<DioException>()));

    expect(logs.join('\n'), isNot(contains('jwt-secret')));
    expect(logs.join('\n'), isNot(contains('Authorization')));
  });

  test("an API error shows status, the backend code and message, and which request failed", () async {
    final logs = captureLogs();
    final dio = buildDio(baseUrl: 'https://api.test', accessToken: () => null)
      ..httpClientAdapter = FakeHttpAdapter((_) => const FakeReply(404, {'code': 'NOT_FOUND', 'message': 'listing not found'}));

    await expectLater(dio.get('/catalog/bags/9b1f'), throwsA(isA<DioException>()));

    expect(logs.last, matches(RegExp(r'W/HTTP +#\d+ 404 \d+ms NOT_FOUND "listing not found" GET /catalog/bags/9b1f$')));
  });

  test('no connection is logged as a network failure', () async {
    final logs = captureLogs();
    final dio = buildDio(baseUrl: 'https://api.test', accessToken: () => null)
      ..httpClientAdapter = (FakeHttpAdapter()..offline = true);

    await expectLater(dio.get('/catalog/bags'), throwsA(isA<DioException>()));

    expect(logs.last, matches(RegExp(r'W/HTTP +#\d+ network \d+ms .+ GET /catalog/bags$')));
  });
}
