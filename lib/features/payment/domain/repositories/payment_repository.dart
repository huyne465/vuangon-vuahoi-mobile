import 'package:dartz/dartz.dart';

import '../../../../core/error/failures.dart';
import '../entities/checkout.dart';

abstract class PaymentRepository {
  /// A new VNPay payment attempt for a ticket held for payment.
  Future<Either<Failure, Checkout>> checkout(String reservationId);
}
