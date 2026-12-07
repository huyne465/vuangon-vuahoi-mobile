import 'package:dartz/dartz.dart';

import '../../../../core/abstracts/base_usecase.dart';
import '../../../../core/error/failures.dart';
import '../entities/reservation.dart';
import '../repositories/reservation_repository.dart';

typedef ReserveParams = ({String listingId, int quantity, String idempotencyKey});

class ReserveBagUsecase implements UseCase<Reservation, ReserveParams> {
  ReserveBagUsecase(this.repository);
  final ReservationRepository repository;

  @override
  Future<Either<Failure, Reservation>> call(ReserveParams p) =>
      repository.reserve(listingId: p.listingId, quantity: p.quantity, idempotencyKey: p.idempotencyKey);
}
