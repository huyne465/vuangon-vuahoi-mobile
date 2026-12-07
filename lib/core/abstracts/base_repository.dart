import 'package:dartz/dartz.dart';

import '../error/exceptions.dart';
import '../error/failures.dart';
import '../logging/app_logger.dart';

/// Repositories wrap datasource calls in [guard], turning data-layer
/// exceptions into domain [Failure]s so blocs never need try/catch.
mixin BaseRepository {
  Future<Either<Failure, T>> guard<T>(Future<T> Function() action) async {
    try {
      return Right(await action());
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message, code: e.code, statusCode: e.statusCode));
    } on NetworkException catch (e) {
      return Left(NetworkFailure(e.message));
    } catch (e, stack) {
      // Our bug (bad parse, missing field): log loudly, but keep the screen alive.
      AppLogger.e('Repo', 'unexpected $e', stack: stack);
      return Left(UnexpectedFailure('$e'));
    }
  }
}
