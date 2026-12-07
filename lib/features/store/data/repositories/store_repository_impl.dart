import 'package:dartz/dartz.dart';

import '../../../../core/abstracts/base_repository.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/store_info.dart';
import '../../domain/repositories/store_repository.dart';
import '../datasources/store_remote_datasource.dart';

class StoreRepositoryImpl with BaseRepository implements StoreRepository {
  StoreRepositoryImpl({required this.remote});
  final StoreRemoteDataSource remote;

  @override
  Future<Either<Failure, StoreInfo>> getStore(String storeId) => guard(() => remote.getStore(storeId));
}
