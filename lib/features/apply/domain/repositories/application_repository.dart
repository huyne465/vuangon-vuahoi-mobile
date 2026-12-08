import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../entities/store_application.dart';

abstract class ApplicationRepository {
  Future<Either<Failure, StoreApplication>> submit(ApplicationForm form);

  /// The user's newest application, null when they never applied.
  Future<Either<Failure, StoreApplication?>> getLatest();
}
