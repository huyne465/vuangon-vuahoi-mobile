import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';

import '../constants/config/env.dart';
import '../network/dio_client.dart';

final sl = GetIt.instance;

/// Wires every layer once at startup.
/// Lifetimes: Dio, datasources, repositories and use cases are lazy singletons;
/// blocs are factories (one per screen), created by BlocProvider in the router.
void initDependencies({String baseUrl = apiBaseUrl}) {
  // Signed out for now; T05 passes the Supabase session token.
  sl.registerLazySingleton<Dio>(() => buildDio(baseUrl: baseUrl, accessToken: () => null));
}
