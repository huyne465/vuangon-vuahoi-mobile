import 'package:equatable/equatable.dart';

import '../../../../core/utils/formatters.dart';
import '../../../catalog/domain/entities/bag.dart';

/// Bags held for the buyer, paid at the store on pickup. Prices are whole VND.
class Reservation extends Equatable {
  const Reservation({
    required this.id,
    required this.code,
    required this.status,
    required this.quantity,
    required this.unitPrice,
    required this.totalPrice,
    required this.pickupStart,
    required this.pickupEnd,
    required this.bagId,
    required this.bagName,
    required this.imageMd,
    required this.store,
    this.qrToken,
    this.cancelledAt,
    this.holdExpiresAt,
    this.pickedUpAt,
    this.pickedUpQuantity,
  });

  final String id;

  /// 8 characters the store types when the QR cannot be scanned.
  final String code;

  /// What the ticket's QR encodes; null unless [isReserved].
  final String? qrToken;

  /// Backend status key: reserved, pending_payment, expired, refund_due, cancelled, picked_up or no_show (others render neutrally).
  final String status;
  final DateTime? cancelledAt;

  /// Deadline to pay while [isPendingPayment]; null otherwise.
  final DateTime? holdExpiresAt;

  /// When the store handed the bags over, and how many.
  final DateTime? pickedUpAt;
  final int? pickedUpQuantity;
  final int quantity;
  final int unitPrice;
  final int totalPrice;
  final DateTime pickupStart;
  final DateTime pickupEnd;
  final String bagId;
  final String bagName;
  final String imageMd;
  final Store store;

  bool get isReserved => status == 'reserved';
  bool get isCancelled => status == 'cancelled';
  bool get isPickedUp => status == 'picked_up';
  bool get isNoShow => status == 'no_show';
  bool get isPendingPayment => status == 'pending_payment';

  /// The online-payment hold ran out (not the pickup window).
  bool get isHoldExpired => status == 'expired';
  bool get isRefundDue => status == 'refund_due';

  /// Still to come: held, and the pickup window has not closed.
  bool isUpcoming(DateTime now) => (isReserved || isPendingPayment) && now.isBefore(pickupEnd);

  /// Buyers can cancel a held ticket until pickup starts.
  bool canCancel(DateTime now) => (isReserved || isPendingPayment) && now.isBefore(pickupStart);

  @override
  List<Object?> get props => [
        id, code, qrToken, status, cancelledAt, holdExpiresAt, pickedUpAt, pickedUpQuantity, quantity, unitPrice, totalPrice, //
        pickupStart, pickupEnd, bagId, bagName, imageMd, store,
      ];
}

/// Most bags one buyer may hold on one Vietnam day (the API answers DAILY_QUOTA_EXCEEDED past it).
const maxBagsPerDay = 3;

/// Bags counted against today's limit, the way the API counts them: held, awaiting payment, picked up or
/// missed (not cancelled, expired or refunded), on tickets whose pickup day is today in Vietnam.
int bagsHeldToday(Iterable<Reservation> tickets, DateTime now) => tickets
    .where((r) => (r.isReserved || r.isPendingPayment || r.isPickedUp || r.isNoShow) && vnDate(r.pickupStart) == vnDate(now))
    .fold(0, (sum, r) => sum + r.quantity);
