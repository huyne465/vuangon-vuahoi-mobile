import 'package:dio/dio.dart';
import 'package:vuangon_vuahoi/core/di/injection.dart';

import 'fake_http_adapter.dart';

/// A fresh DI graph for one test: real Dio, interceptors, datasources and
/// repositories, with [FakeHttpAdapter] standing in for the network.
Future<FakeHttpAdapter> useFakeApi([Object? Function(RequestOptions options)? respond]) async {
  await sl.reset();
  initDependencies(baseUrl: 'https://api.test');
  final adapter = FakeHttpAdapter(respond);
  sl<Dio>().httpClientAdapter = adapter;
  return adapter;
}
