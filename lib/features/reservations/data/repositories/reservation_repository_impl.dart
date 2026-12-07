import 'dart:async';

import 'package:dartz/dartz.dart';

import '../../../../core/abstracts/base_repository.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/reservation.dart';
import '../../domain/repositories/reservation_repository.dart';
import '../datasources/reservation_remote_datasource.dart';

class ReservationRepositoryImpl with BaseRepository implements ReservationRepository {
  ReservationRepositoryImpl({required this.remote});
  final ReservationRemoteDataSource remote;
  final _changes = StreamController<void>.broadcast();

  @override
  Stream<void> get changes => _changes.stream;

  /// Runs [call]; once it succeeded, tells [changes] listeners.
  Future<Either<Failure, T>> _changing<T>(Future<T> Function() call) async {
    final result = await guard(call);
    if (result.isRight()) _changes.add(null);
    return result;
  }

  @override
  Future<Either<Failure, Reservation>> reserve({
    required String listingId,
    required int quantity,
    required String idempotencyKey,
  }) =>
      _changing(() => remote.reserve(listingId, quantity, idempotencyKey));

  @override
  Future<Either<Failure, List<Reservation>>> getMine() => guard(remote.getMine);

  @override
  Future<Either<Failure, Reservation>> getOne(String id) => guard(() => remote.getOne(id));

  @override
  Future<Either<Failure, Reservation>> cancel(String id) => _changing(() => remote.cancel(id));
}
