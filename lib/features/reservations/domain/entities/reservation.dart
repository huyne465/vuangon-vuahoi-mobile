import 'package:equatable/equatable.dart';

import '../../../catalog/domain/entities/bag.dart';

/// The buyer's problem report on a picked-up bag, and where the store/admin review stands.
class ReservationIssue extends Equatable {
  const ReservationIssue({required this.status, this.note});

  /// pending, approved or rejected.
  final String status;

  /// Why it was rejected, when the reviewer said.
  final String? note;

  @override
  List<Object?> get props => [status, note];
}

/// Bags held for the buyer (paid online, or at the store on pickup when payments are off). Prices are whole VND.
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
    this.cancelledBy,
    this.cancelReason,
    this.issue,
    this.paymentMethod,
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

  /// Who cancelled (buyer, store or system) and why (sold_out, closed or other); null when not cancelled.
  final String? cancelledBy;
  final String? cancelReason;

  /// The buyer's report on the bags; null when none was sent.
  final ReservationIssue? issue;

  /// `online` (VNPAY) or `cash` (at the counter); null from servers that predate the choice.
  final String? paymentMethod;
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
  bool get isCash => paymentMethod == 'cash';
  bool get isPendingPayment => status == 'pending_payment';

  /// The online-payment hold ran out (not the pickup window).
  bool get isHoldExpired => status == 'expired';
  bool get isRefundDue => status == 'refund_due';

  /// Still to come: held, and the pickup window has not closed.
  bool isUpcoming(DateTime now) => (isReserved || isPendingPayment) && now.isBefore(pickupEnd);

  /// Buyers can cancel a held ticket until pickup starts.
  bool canCancel(DateTime now) => (isReserved || isPendingPayment) && now.isBefore(pickupStart);

  bool get isCancelledByStore => cancelledBy == 'store';

  /// The buyer may report a problem until 2 hours after pickup, once.
  bool canReportIssue(DateTime now) =>
      isPickedUp && issue == null && pickedUpAt != null && !now.isAfter(pickedUpAt!.add(const Duration(hours: 2)));

  @override
  List<Object?> get props => [
        id, code, qrToken, status, cancelledAt, holdExpiresAt, pickedUpAt, pickedUpQuantity, cancelledBy, cancelReason, issue, paymentMethod, quantity, unitPrice, totalPrice, //
        pickupStart, pickupEnd, bagId, bagName, imageMd, store,
      ];
}
