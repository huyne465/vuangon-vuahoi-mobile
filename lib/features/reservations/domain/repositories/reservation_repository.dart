import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../entities/reservation.dart';

abstract class ReservationRepository {
  /// Holds [quantity] bags of [listingId]. The same [idempotencyKey] never books twice:
  /// a retry returns the first reservation.
  Future<Either<Failure, Reservation>> reserve({
    required String listingId,
    required int quantity,
    required String idempotencyKey,
  });
}
