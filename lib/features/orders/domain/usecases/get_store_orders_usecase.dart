import 'package:dartz/dartz.dart';

import '../../../../core/abstracts/base_usecase.dart';
import '../../../../core/error/failures.dart';
import '../entities/store_orders.dart';
import '../repositories/orders_repository.dart';

class GetStoreOrdersUsecase implements UseCase<StoreOrders, String> {
  GetStoreOrdersUsecase(this.repository);
  final OrdersRepository repository;

  @override
  Future<Either<Failure, StoreOrders>> call(String storeId) =>
      repository.today(storeId);
}
