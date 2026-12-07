import 'package:dartz/dartz.dart';

import '../../../../core/abstracts/base_usecase.dart';
import '../../../../core/error/failures.dart';
import '../entities/bag.dart';
import '../repositories/catalog_repository.dart';

class GetBagUsecase extends UseCase<Bag, String> {
  GetBagUsecase(this.repository);
  final CatalogRepository repository;

  @override
  Future<Either<Failure, Bag>> call(String id) => repository.getBag(id);
}
