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
  });

  final String id;

  /// 8 characters the store types when the QR cannot be scanned.
  final String code;

  /// Backend status key: reserved (more arrive with cancelling and pickup).
  final String status;
  final int quantity;
  final int unitPrice;
  final int totalPrice;
  final DateTime pickupStart;
  final DateTime pickupEnd;
  final String bagId;
  final String bagName;
  final String imageMd;
  final Store store;

  @override
  List<Object?> get props =>
      [id, code, status, quantity, unitPrice, totalPrice, pickupStart, pickupEnd, bagId, bagName, imageMd, store];
}
