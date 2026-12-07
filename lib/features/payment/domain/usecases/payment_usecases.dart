import 'package:dartz/dartz.dart';

import '../../../../core/abstracts/base_usecase.dart';
import '../../../../core/error/failures.dart';
import '../entities/checkout.dart';
import '../repositories/payment_repository.dart';

class CheckoutUsecase implements UseCase<Checkout, String> {
  CheckoutUsecase(this.repository);
  final PaymentRepository repository;

  @override
  Future<Either<Failure, Checkout>> call(String reservationId) =>
      repository.checkout(reservationId);
}
