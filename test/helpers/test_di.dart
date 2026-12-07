import 'package:dio/dio.dart';
import 'package:vuangon_vuahoi/core/di/injection.dart';
import 'package:vuangon_vuahoi/features/auth/data/datasources/auth_remote_datasource.dart';

import 'fake_auth_datasource.dart';
import 'fake_http_adapter.dart';

/// A fresh DI graph for one test: real Dio, interceptors, datasources and
/// repositories, with [FakeHttpAdapter] standing in for the network and
/// [FakeAuthDataSource] for Supabase Auth (signed out; reach it with [fakeAuth]).
Future<FakeHttpAdapter> useFakeApi([Object? Function(RequestOptions options)? respond]) async {
  await sl.reset();
  initDependencies(baseUrl: 'https://api.test');
  sl.unregister<AuthRemoteDataSource>();
  sl.registerSingleton<AuthRemoteDataSource>(FakeAuthDataSource());
  final adapter = FakeHttpAdapter(respond);
  sl<Dio>().httpClientAdapter = adapter;
  return adapter;
}

FakeAuthDataSource get fakeAuth => sl<AuthRemoteDataSource>() as FakeAuthDataSource;
