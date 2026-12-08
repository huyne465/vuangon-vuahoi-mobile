import 'package:equatable/equatable.dart';

enum OrderStatus { reserved, pickedUp, noShow, cancelled }

/// Why the store cancels a ticket; [wire] is what the API expects.
enum CancelReason {
  soldOut('sold_out', 'Hết túi'),
  closed('closed', 'Quán đóng cửa'),
  other('other', 'Lý do khác');

  const CancelReason(this.wire, this.label);
  final String wire;
  final String label;
}

/// One ticket in the store's day list. Holds the buyer's name: keep it out of logs.
class StoreOrder extends Equatable {
  const StoreOrder({
    required this.id,
    required this.code,
    required this.status,
    required this.quantity,
    required this.pickedUpQuantity,
    required this.unitPrice,
    required this.bagName,
    required this.buyerName,
    required this.pickupStart,
    required this.pickupEnd,
    this.cancelledBy,
    this.cancelReason,
    this.paymentMethod,
  });
  final String id;
  final String code;
  final OrderStatus status;
  final int quantity;
  final int? pickedUpQuantity;
  final int unitPrice;
  final String bagName;
  final String? buyerName;
  final DateTime pickupStart;
  final DateTime pickupEnd;

  /// For a cancelled ticket: `store` or `buyer`, and the store's reason (`sold_out`, `closed`, `other`).
  final String? cancelledBy;
  final String? cancelReason;

  /// `online` or `cash`; null from servers that predate the choice.
  final String? paymentMethod;

  /// Bags that changed hands for a picked-up ticket, else what was reserved.
  int get bags => status == OrderStatus.pickedUp
      ? (pickedUpQuantity ?? quantity)
      : quantity;
  int get amount => unitPrice * bags;

  @override
  List<Object?> get props => [
    id,
    code,
    status,
    quantity,
    pickedUpQuantity,
    unitPrice,
    bagName,
    buyerName,
    pickupStart,
    pickupEnd,
    cancelledBy,
    cancelReason,
    paymentMethod,
  ];
}

class OrderTotals extends Equatable {
  const OrderTotals({this.tickets = 0, this.bags = 0, this.amountVnd = 0});
  final int tickets;
  final int bags;
  final int amountVnd;

  @override
  List<Object?> get props => [tickets, bags, amountVnd];
}

class StoreOrders extends Equatable {
  const StoreOrders({
    required this.toCollect,
    required this.pickedUp,
    required this.noShow,
    required this.cancelled,
    required this.items,
  });
  final OrderTotals toCollect;
  final OrderTotals pickedUp;
  final OrderTotals noShow;
  final OrderTotals cancelled;
  final List<StoreOrder> items;

  @override
  List<Object?> get props => [toCollect, pickedUp, noShow, cancelled, items];
}
