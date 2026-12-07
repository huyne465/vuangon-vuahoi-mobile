import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../entities/bag.dart';
import '../entities/bag_query.dart';

abstract class CatalogRepository {
  /// Bags still bookable today (Vietnam date), matching [query].
  Future<Either<Failure, List<Bag>>> getBags(BagQuery query);

  /// One bag, even if it can no longer be booked (see [Bag.available]).
  Future<Either<Failure, Bag>> getBag(String id);
}
