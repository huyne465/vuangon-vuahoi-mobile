import 'package:dartz/dartz.dart';

import '../../../../core/abstracts/base_repository.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/bag.dart';
import '../../domain/entities/bag_query.dart';
import '../../domain/repositories/catalog_repository.dart';
import '../datasources/catalog_remote_datasource.dart';

class CatalogRepositoryImpl with BaseRepository implements CatalogRepository {
  CatalogRepositoryImpl({required this.remote});
  final CatalogRemoteDataSource remote;

  @override
  Future<Either<Failure, List<Bag>>> getBags(BagQuery query) => guard(() => remote.getBags(query));

  @override
  Future<Either<Failure, Bag>> getBag(String id) => guard(() => remote.getBag(id));
}
