import 'package:dartz/dartz.dart';

import '../../../../core/abstracts/base_repository.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/revenue.dart';
import '../../domain/repositories/revenue_repository.dart';
import '../datasources/revenue_remote_datasource.dart';

class RevenueRepositoryImpl with BaseRepository implements RevenueRepository {
  RevenueRepositoryImpl({required this.remote});
  final RevenueRemoteDataSource remote;

  @override
  Future<Either<Failure, Revenue>> get(String storeId, {required String from, required String to}) =>
      guard(() => remote.get(storeId, from, to));
}
