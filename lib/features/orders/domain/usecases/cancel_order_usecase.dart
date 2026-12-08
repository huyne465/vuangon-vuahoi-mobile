import 'package:dartz/dartz.dart';

import '../../../../core/abstracts/base_usecase.dart';
import '../../../../core/error/failures.dart';
import '../entities/store_orders.dart';
import '../repositories/orders_repository.dart';

typedef CancelOrderParams = ({
  String storeId,
  String id,
  CancelReason reason,
  String? note,
});

class CancelOrderUsecase implements UseCase<Unit, CancelOrderParams> {
  CancelOrderUsecase(this.repository);
  final OrdersRepository repository;

  @override
  Future<Either<Failure, Unit>> call(CancelOrderParams p) =>
      repository.cancel(p.storeId, p.id, p.reason, p.note);
}
