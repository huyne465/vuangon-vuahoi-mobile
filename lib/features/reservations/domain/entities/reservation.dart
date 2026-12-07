import 'package:equatable/equatable.dart';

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
    this.pickedUpAt,
    this.pickedUpQuantity,
  });

  final String id;

  /// 8 characters the store types when the QR cannot be scanned.
  final String code;

  /// What the ticket's QR encodes; null unless [isReserved].
  final String? qrToken;

  /// Backend status key: reserved, cancelled, picked_up or no_show.
  final String status;
  final DateTime? cancelledAt;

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

  /// Still to come: held, and the pickup window has not closed.
  bool isUpcoming(DateTime now) => isReserved && now.isBefore(pickupEnd);

  /// Buyers can cancel a held ticket until pickup starts.
  bool canCancel(DateTime now) => isReserved && now.isBefore(pickupStart);

  @override
  List<Object?> get props => [
        id, code, qrToken, status, cancelledAt, pickedUpAt, pickedUpQuantity, quantity, unitPrice, totalPrice, //
        pickupStart, pickupEnd, bagId, bagName, imageMd, store,
      ];
}
