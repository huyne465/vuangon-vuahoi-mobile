import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../entities/reservation.dart';

abstract class ReservationRepository {
  /// Fires after this app books or cancels, so ticket lists can reload.
  Stream<void> get changes;

  /// Tells [changes] listeners that tickets changed outside this repository (e.g. an online payment was confirmed).
  void markChanged();

  /// Holds [quantity] bags of [listingId]. The same [idempotencyKey] never books twice:
  /// a retry returns the first reservation.
  Future<Either<Failure, Reservation>> reserve({
    required String listingId,
    required int quantity,
    required String idempotencyKey,
  });

  /// The signed-in buyer's tickets, latest pickup first.
  Future<Either<Failure, List<Reservation>>> getMine();

  Future<Either<Failure, Reservation>> getOne(String id);

  /// Until pickup starts; cancelling twice returns the same cancelled ticket.
  Future<Either<Failure, Reservation>> cancel(String id);
}
