import 'package:dartz/dartz.dart';

import '../../../../core/abstracts/base_usecase.dart';
import '../../../../core/error/failures.dart';
import '../entities/listing.dart';
import '../repositories/schedule_repository.dart';

class GetScheduleUsecase implements UseCase<ScheduleDay, ({String storeId, String date})> {
  GetScheduleUsecase(this.repository);
  final ScheduleRepository repository;

  @override
  Future<Either<Failure, ScheduleDay>> call(({String storeId, String date}) p) => repository.day(p.storeId, p.date);
}

/// Adds [draft] to the day, or, given [existing], sends only what changed.
class SaveListingUsecase
    implements UseCase<Listing, ({String storeId, String date, Listing? existing, ListingDraft draft})> {
  SaveListingUsecase(this.repository);
  final ScheduleRepository repository;

  @override
  Future<Either<Failure, Listing>> call(({String storeId, String date, Listing? existing, ListingDraft draft}) p) {
    final existing = p.existing;
    if (existing == null) return repository.add(p.storeId, p.date, p.draft);
    String? changed(String value, String old) => value == old ? null : value;
    return repository.update(
      p.storeId,
      existing.id,
      quantity: p.draft.quantity == existing.quantityTotal ? null : p.draft.quantity,
      pickupStart: changed(p.draft.pickupStart, _hm(existing.pickupStart)),
      pickupEnd: changed(p.draft.pickupEnd, _hm(existing.pickupEnd)),
    );
  }
}

String _hm(DateTime t) {
  final vn = t.toUtc().add(const Duration(hours: 7));
  return '${vn.hour.toString().padLeft(2, '0')}:${vn.minute.toString().padLeft(2, '0')}';
}

class SetListingPausedUsecase implements UseCase<Listing, ({String storeId, String listingId, bool paused})> {
  SetListingPausedUsecase(this.repository);
  final ScheduleRepository repository;

  @override
  Future<Either<Failure, Listing>> call(({String storeId, String listingId, bool paused}) p) =>
      repository.setPaused(p.storeId, p.listingId, p.paused);
}

class CopyPreviousDayUsecase implements UseCase<ScheduleDay, ({String storeId, String to})> {
  CopyPreviousDayUsecase(this.repository);
  final ScheduleRepository repository;

  @override
  Future<Either<Failure, ScheduleDay>> call(({String storeId, String to}) p) =>
      repository.copyPreviousDay(p.storeId, p.to);
}
