import 'package:dartz/dartz.dart';

import '../../../../core/abstracts/base_usecase.dart';
import '../../../../core/error/failures.dart';
import '../entities/store_application.dart';
import '../repositories/application_repository.dart';

class SubmitApplicationUsecase
    implements UseCase<StoreApplication, ApplicationForm> {
  SubmitApplicationUsecase(this.repository);
  final ApplicationRepository repository;

  @override
  Future<Either<Failure, StoreApplication>> call(ApplicationForm form) =>
      repository.submit(form);
}

class GetLatestApplicationUsecase
    implements UseCase<StoreApplication?, NoParams> {
  GetLatestApplicationUsecase(this.repository);
  final ApplicationRepository repository;

  @override
  Future<Either<Failure, StoreApplication?>> call(NoParams _) =>
      repository.getLatest();
}
