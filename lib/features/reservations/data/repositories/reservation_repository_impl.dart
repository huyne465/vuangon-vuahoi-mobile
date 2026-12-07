import 'package:dartz/dartz.dart';

import '../../../../core/abstracts/base_repository.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/reservation.dart';
import '../../domain/repositories/reservation_repository.dart';
import '../datasources/reservation_remote_datasource.dart';

class ReservationRepositoryImpl with BaseRepository implements ReservationRepository {
  ReservationRepositoryImpl({required this.remote});
  final ReservationRemoteDataSource remote;

  @override
  Future<Either<Failure, Reservation>> reserve({
    required String listingId,
    required int quantity,
    required String idempotencyKey,
  }) =>
      guard(() => remote.reserve(listingId, quantity, idempotencyKey));
}
