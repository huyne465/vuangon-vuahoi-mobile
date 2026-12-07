import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../entities/store_info.dart';

abstract class StoreRepository {
  /// Fails with `ServerFailure(code: 'FORBIDDEN')` when the account is not a member.
  Future<Either<Failure, StoreInfo>> getStore(String storeId);
}
