import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../entities/pickup_check.dart';

abstract class PickupRepository {
  /// [code] is the QR content or the 8-character backup code. 404 `RESERVATION_NOT_FOUND` for any ticket of another store.
  Future<Either<Failure, PickupCheck>> verify(String storeId, String code);

  /// 409 `ALREADY_PICKED_UP`, `PICKUP_WINDOW_CLOSED` or `RESERVATION_CANCELLED` when it can no longer be handed over.
  Future<Either<Failure, PickupCheck>> confirm(String storeId, String id, int quantity);
}
