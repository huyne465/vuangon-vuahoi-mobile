import 'package:dartz/dartz.dart';

import '../../../../core/abstracts/base_usecase.dart';
import '../../../../core/error/failures.dart';
import '../entities/store_info.dart';
import '../repositories/store_repository.dart';

class GetStoreUsecase implements UseCase<StoreInfo, String> {
  GetStoreUsecase(this.repository);
  final StoreRepository repository;

  @override
  Future<Either<Failure, StoreInfo>> call(String storeId) => repository.getStore(storeId);
}
