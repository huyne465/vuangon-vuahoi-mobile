import 'package:dartz/dartz.dart';

import '../../../../core/abstracts/base_repository.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/checkout.dart';
import '../../domain/repositories/payment_repository.dart';
import '../datasources/payment_remote_datasource.dart';

class PaymentRepositoryImpl with BaseRepository implements PaymentRepository {
  PaymentRepositoryImpl({required this.remote});
  final PaymentRemoteDataSource remote;

  @override
  Future<Either<Failure, Checkout>> checkout(String reservationId) =>
      guard(() => remote.checkout(reservationId));
}
