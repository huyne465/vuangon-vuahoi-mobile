import 'package:dartz/dartz.dart';

import '../../../../core/abstracts/base_usecase.dart';
import '../../../../core/error/failures.dart';
import '../entities/revenue.dart';
import '../repositories/revenue_repository.dart';

typedef RevenueParams = ({String storeId, String from, String to});

class GetRevenueUsecase implements UseCase<Revenue, RevenueParams> {
  GetRevenueUsecase(this.repository);
  final RevenueRepository repository;

  @override
  Future<Either<Failure, Revenue>> call(RevenueParams p) => repository.get(p.storeId, from: p.from, to: p.to);
}
