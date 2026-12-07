import 'package:dartz/dartz.dart';

import '../error/failures.dart';

/// One business action. Call it like a function: `await getBags(query)`.
abstract class UseCase<T, Params> {
  Future<Either<Failure, T>> call(Params params);
}
