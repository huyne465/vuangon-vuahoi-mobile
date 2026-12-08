import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../entities/store_orders.dart';

abstract class OrdersRepository {
  /// Today's tickets of the store. Fails with `ServerFailure(code: 'FORBIDDEN')` when the account is not a member.
  Future<Either<Failure, StoreOrders>> today(String storeId);

  /// Owner only. Fails with FORBIDDEN (staff) or CANCEL_NOT_ALLOWED (no longer `reserved`). Paid tickets are refunded by the server.
  Future<Either<Failure, Unit>> cancel(String storeId, String id, CancelReason reason, String? note);
}
