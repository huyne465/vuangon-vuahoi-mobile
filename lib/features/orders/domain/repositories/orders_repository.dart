import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../entities/store_orders.dart';

abstract class OrdersRepository {
  /// Today's tickets of the store. Fails with `ServerFailure(code: 'FORBIDDEN')` when the account is not a member.
  Future<Either<Failure, StoreOrders>> today(String storeId);
}
