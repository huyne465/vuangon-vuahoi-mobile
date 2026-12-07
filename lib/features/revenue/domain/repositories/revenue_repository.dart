import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../entities/revenue.dart';

abstract class RevenueRepository {
  /// Owners only (staff get FORBIDDEN). Dates are Vietnam dates, YYYY-MM-DD.
  Future<Either<Failure, Revenue>> get(String storeId, {required String from, required String to});
}
