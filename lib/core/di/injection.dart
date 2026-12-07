import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';

import '../../features/catalog/data/datasources/catalog_remote_datasource.dart';
import '../../features/catalog/data/repositories/catalog_repository_impl.dart';
import '../../features/catalog/domain/entities/bag.dart';
import '../../features/catalog/domain/repositories/catalog_repository.dart';
import '../../features/catalog/domain/usecases/get_bag_usecase.dart';
import '../../features/catalog/domain/usecases/get_bags_usecase.dart';
import '../../features/catalog/presentation/bloc/bag_detail_bloc.dart';
import '../../features/catalog/presentation/bloc/discover_bloc.dart';
import '../constants/config/env.dart';
import '../network/dio_client.dart';

final sl = GetIt.instance;

/// Wires every layer once at startup.
/// Lifetimes: Dio, datasources, repositories and use cases are lazy singletons;
/// blocs are factories (one per screen), created by BlocProvider in the router.
void initDependencies({String baseUrl = apiBaseUrl}) {
  // Signed out for now; T05 passes the Supabase session token.
  sl.registerLazySingleton<Dio>(() => buildDio(baseUrl: baseUrl, accessToken: () => null));

  // Catalog
  sl.registerLazySingleton<CatalogRemoteDataSource>(() => CatalogRemoteDataSourceImpl(sl()));
  sl.registerLazySingleton<CatalogRepository>(() => CatalogRepositoryImpl(remote: sl()));
  sl.registerLazySingleton(() => GetBagsUsecase(sl()));
  sl.registerLazySingleton(() => GetBagUsecase(sl()));
  sl.registerFactory(() => DiscoverBloc(getBags: sl()));
  // sl<BagDetailBloc>(param1: id, param2: bagFromTheList)
  sl.registerFactoryParam<BagDetailBloc, String, Bag?>(
    (id, initial) => BagDetailBloc(getBag: sl(), id: id, initial: initial),
  );
}
