import 'package:dartz/dartz.dart';

import '../../../../core/abstracts/base_repository.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/store_application.dart';
import '../../domain/repositories/application_repository.dart';
import '../datasources/application_remote_datasource.dart';

class ApplicationRepositoryImpl
    with BaseRepository
    implements ApplicationRepository {
  ApplicationRepositoryImpl({required this.remote});
  final ApplicationRemoteDataSource remote;

  @override
  Future<Either<Failure, StoreApplication>> submit(ApplicationForm form) =>
      guard(() => remote.submit(form));

  @override
  Future<Either<Failure, StoreApplication?>> getLatest() =>
      guard(remote.getLatest);
}
