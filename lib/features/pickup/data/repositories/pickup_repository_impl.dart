import 'package:dartz/dartz.dart';

import '../../../../core/abstracts/base_repository.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/pickup_check.dart';
import '../../domain/repositories/pickup_repository.dart';
import '../datasources/pickup_remote_datasource.dart';

class PickupRepositoryImpl with BaseRepository implements PickupRepository {
  PickupRepositoryImpl({required this.remote});
  final PickupRemoteDataSource remote;

  @override
  Future<Either<Failure, PickupCheck>> verify(String storeId, String code) => guard(() => remote.verify(storeId, code));

  @override
  Future<Either<Failure, PickupCheck>> confirm(String storeId, String id, int quantity) =>
      guard(() => remote.confirm(storeId, id, quantity));
}
