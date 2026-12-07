import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../entities/listing.dart';

abstract class ScheduleRepository {
  Future<Either<Failure, ScheduleDay>> day(String storeId, String date);
  Future<Either<Failure, Listing>> add(String storeId, String date, ListingDraft draft);

  /// Only the fields given change.
  Future<Either<Failure, Listing>> update(
    String storeId,
    String listingId, {
    int? quantity,
    String? pickupStart,
    String? pickupEnd,
  });
  Future<Either<Failure, Listing>> setPaused(String storeId, String listingId, bool paused);

  /// Copies the day before [to] onto [to].
  Future<Either<Failure, ScheduleDay>> copyPreviousDay(String storeId, String to);
}
