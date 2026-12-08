import 'dart:async';

import 'package:dartz/dartz.dart';

import '../../../../core/abstracts/base_repository.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../core/media/photo_picker.dart';
import '../../domain/entities/reservation.dart';
import '../../domain/pickup_reminders.dart';
import '../../domain/repositories/reservation_repository.dart';
import '../datasources/reservation_remote_datasource.dart';

class ReservationRepositoryImpl with BaseRepository implements ReservationRepository {
  ReservationRepositoryImpl({required this.remote, required this.reminders});
  final ReservationRemoteDataSource remote;
  final PickupReminders reminders;
  final _changes = StreamController<void>.broadcast();

  @override
  Stream<void> get changes => _changes.stream;

  @override
  void markChanged() => _changes.add(null);

  /// Runs [call]; once it succeeded, tells [changes] listeners.
  Future<Either<Failure, T>> _changing<T>(Future<T> Function() call) async {
    final result = await guard(call);
    if (result.isRight()) _changes.add(null);
    return result;
  }

  /// Reminders follow what the server confirmed: every booking, cancel and ticket list passes through here.
  /// Fire and forget: the permission dialog or a plugin error must never hold up or fail the call.
  void _remind(Future<void> Function() change) {
    change().catchError((Object e, StackTrace st) => AppLogger.w('Reminders', 'failed', error: e, stack: st));
  }

  @override
  Future<Either<Failure, Reservation>> reserve({
    required String listingId,
    required int quantity,
    required String idempotencyKey,
    String? paymentMethod,
  }) =>
      _changing(() => remote.reserve(listingId, quantity, idempotencyKey, paymentMethod)).then((result) {
        result.forEach((r) => _remind(() async {
              await reminders.requestPermission(); // first booking: the moment the buyer sees why
              await reminders.schedule(r);
            }));
        return result;
      });

  @override
  Future<Either<Failure, List<Reservation>>> getMine() => guard(remote.getMine).then((result) {
        result.forEach((mine) => _remind(() => reminders.sync(mine)));
        return result;
      });

  @override
  Future<Either<Failure, Reservation>> getOne(String id) => guard(() => remote.getOne(id));

  @override
  Future<Either<Failure, Reservation>> cancel(String id) => _changing(() => remote.cancel(id)).then((result) {
        result.forEach((_) => _remind(() => reminders.cancel(id)));
        return result;
      });

  @override
  Future<Either<Failure, ReservationIssue>> reportIssue(String id, PickedPhoto photo, String description) =>
      _changing(() => remote.reportIssue(id, photo, description));
}
