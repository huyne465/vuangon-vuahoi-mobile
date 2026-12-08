import 'package:dartz/dartz.dart';

import '../../../../core/abstracts/base_repository.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/store_orders.dart';
import '../../domain/repositories/orders_repository.dart';
import '../datasources/orders_remote_datasource.dart';

class OrdersRepositoryImpl with BaseRepository implements OrdersRepository {
  OrdersRepositoryImpl({required this.remote});
  final OrdersRemoteDataSource remote;

  @override
  Future<Either<Failure, StoreOrders>> today(String storeId) =>
      guard(() => remote.today(storeId));

  @override
  Future<Either<Failure, Unit>> cancel(
    String storeId,
    String id,
    CancelReason reason,
    String? note,
  ) => guard(() async {
    await remote.cancel(storeId, id, reason, note);
    return unit;
  });
}
