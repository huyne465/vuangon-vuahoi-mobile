import 'package:dartz/dartz.dart';

import '../../../../core/abstracts/base_repository.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/listing.dart';
import '../../domain/repositories/schedule_repository.dart';
import '../datasources/schedule_remote_datasource.dart';

class ScheduleRepositoryImpl with BaseRepository implements ScheduleRepository {
  ScheduleRepositoryImpl({required this.remote});
  final ScheduleRemoteDataSource remote;

  @override
  Future<Either<Failure, ScheduleDay>> day(String storeId, String date) => guard(() => remote.day(storeId, date));

  @override
  Future<Either<Failure, Listing>> add(String storeId, String date, ListingDraft draft) =>
      guard(() => remote.add(storeId, date, draft));

  @override
  Future<Either<Failure, Listing>> update(
    String storeId,
    String listingId, {
    int? quantity,
    String? pickupStart,
    String? pickupEnd,
  }) => guard(
    () => remote.update(storeId, listingId, {
      'quantity': ?quantity,
      'pickupStart': ?pickupStart,
      'pickupEnd': ?pickupEnd,
    }),
  );

  @override
  Future<Either<Failure, Listing>> setPaused(String storeId, String listingId, bool paused) =>
      guard(() => remote.setPaused(storeId, listingId, paused));

  @override
  Future<Either<Failure, ScheduleDay>> copyPreviousDay(String storeId, String to) =>
      guard(() => remote.copy(storeId, to));
}
