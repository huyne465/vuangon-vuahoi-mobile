import 'package:dartz/dartz.dart';

import '../../../../core/abstracts/base_usecase.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/media/photo_picker.dart';
import '../entities/reservation.dart';
import '../repositories/reservation_repository.dart';

typedef ReserveParams = ({String listingId, int quantity, String idempotencyKey, String? paymentMethod});

class ReserveBagUsecase implements UseCase<Reservation, ReserveParams> {
  ReserveBagUsecase(this.repository);
  final ReservationRepository repository;

  @override
  Future<Either<Failure, Reservation>> call(ReserveParams p) =>
      repository.reserve(listingId: p.listingId, quantity: p.quantity, idempotencyKey: p.idempotencyKey, paymentMethod: p.paymentMethod);
}

class GetMyReservationsUsecase implements UseCase<List<Reservation>, NoParams> {
  GetMyReservationsUsecase(this.repository);
  final ReservationRepository repository;

  @override
  Future<Either<Failure, List<Reservation>>> call(NoParams _) => repository.getMine();
}

class GetReservationUsecase implements UseCase<Reservation, String> {
  GetReservationUsecase(this.repository);
  final ReservationRepository repository;

  @override
  Future<Either<Failure, Reservation>> call(String id) => repository.getOne(id);
}

class CancelReservationUsecase implements UseCase<Reservation, String> {
  CancelReservationUsecase(this.repository);
  final ReservationRepository repository;

  @override
  Future<Either<Failure, Reservation>> call(String id) => repository.cancel(id);
}

typedef ReportIssueParams = ({String id, PickedPhoto photo, String description});

class ReportIssueUsecase implements UseCase<ReservationIssue, ReportIssueParams> {
  ReportIssueUsecase(this.repository);
  final ReservationRepository repository;

  @override
  Future<Either<Failure, ReservationIssue>> call(ReportIssueParams p) => repository.reportIssue(p.id, p.photo, p.description);
}

/// Fires after a booking or a cancel made in this app.
class WatchReservationChangesUsecase {
  WatchReservationChangesUsecase(this.repository);
  final ReservationRepository repository;

  Stream<void> call() => repository.changes;
}

/// Reloads ticket lists (and with them the pickup reminders) after a change made elsewhere, such as a payment.
class AnnounceReservationsChangedUsecase {
  AnnounceReservationsChangedUsecase(this.repository);
  final ReservationRepository repository;

  void call() => repository.markChanged();
}
