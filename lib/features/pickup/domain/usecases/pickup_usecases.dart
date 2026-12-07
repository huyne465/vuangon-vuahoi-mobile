import 'package:dartz/dartz.dart';

import '../../../../core/abstracts/base_usecase.dart';
import '../../../../core/error/failures.dart';
import '../entities/pickup_check.dart';
import '../repositories/pickup_repository.dart';

class VerifyPickupUsecase implements UseCase<PickupCheck, ({String storeId, String code})> {
  VerifyPickupUsecase(this.repository);
  final PickupRepository repository;

  @override
  Future<Either<Failure, PickupCheck>> call(({String storeId, String code}) p) => repository.verify(p.storeId, p.code);
}

class ConfirmPickupUsecase implements UseCase<PickupCheck, ({String storeId, String id, int quantity})> {
  ConfirmPickupUsecase(this.repository);
  final PickupRepository repository;

  @override
  Future<Either<Failure, PickupCheck>> call(({String storeId, String id, int quantity}) p) =>
      repository.confirm(p.storeId, p.id, p.quantity);
}
