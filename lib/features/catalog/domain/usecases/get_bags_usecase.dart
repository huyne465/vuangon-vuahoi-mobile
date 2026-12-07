import 'package:dartz/dartz.dart';

import '../../../../core/abstracts/base_usecase.dart';
import '../../../../core/error/failures.dart';
import '../entities/bag.dart';
import '../entities/bag_query.dart';
import '../repositories/catalog_repository.dart';

class GetBagsUsecase extends UseCase<List<Bag>, BagQuery> {
  GetBagsUsecase(this.repository);
  final CatalogRepository repository;

  @override
  Future<Either<Failure, List<Bag>>> call(BagQuery query) => repository.getBags(query);
}
